import os,subprocess as sp,threading,sys,pathlib,plistlib,tempfile,http.server,functools,uuid,shutil,time
root=pathlib.Path.cwd()
tmp=pathlib.Path(tempfile.mkdtemp(dir=root));dist=tmp/'serve';dist.mkdir();app=tmp/'Probe.app';p=app/'Contents/Info.plist'
print(tmp,flush=True)
def run(*a):sp.run([str(x) for x in a],check=True)
run('ditto','local/Probe.app',app)
key='it.lucademarini.pavobar.probe.'+uuid.uuid4().hex
http=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=str(dist)))
url=f'http://127.0.0.1:{http.server_port}/'
threading.Thread(target=http.serve_forever,daemon=True).start()
prefs=plistlib.loads(p.read_bytes())
prefs.update(SUFeedURL=url+'appcast.xml',CFBundleIdentifier=key,CFBundleExecutable='Probe',CFBundleName='Probe',CFBundleDisplayName='Probe')
prefs.pop('CFBundleIconFile',None)
def prepare(n):
 prefs.update(CFBundleVersion=str(n),CFBundleShortVersionString='0.'+str(n))
 p.write_bytes(plistlib.dumps(prefs))
 run('codesign','--force','--sign','-',app)
prepare(16)
run('ditto','-c','-k','--norsrc','--keepParent',app,dist/'Probe.zip')
run('sdk/bin/generate_appcast','--ed-key-file','test.seed','--maximum-deltas','0','--download-url-prefix',url,dist)
run('sdk/bin/sign_update','--verify','--ed-key-file','test.seed',dist/'appcast.xml')
prepare(15)
mode=sys.argv[1] if len(sys.argv)>1 else 'normal'
if len(sys.argv)>1:
 if sys.argv[1]=='badzip':
  z=dist/'Probe.zip'; b=bytearray(z.read_bytes());b[300]^=1;z.write_bytes(b)
 if sys.argv[1]=='badfeed':
  z=dist/'appcast.xml';z.write_bytes(z.read_bytes().replace(b'<title>0.16',b'<title>9.16'))
 if mode=='old':prepare(17)
 if mode=='empty':
  z=dist/'appcast.xml'
  z.write_text('<?xml version="1.0"?><rss version="2.0"><channel><title>Test</title></channel></rss>')
  run('sdk/bin/sign_update','--ed-key-file','test.seed',z)
run('/usr/bin/open','-g','-n','-W','--stdout',tmp/'log','--stderr',tmp/'err',app)
time.sleep(2)
log=(tmp/'log').read_text()
v=plistlib.loads(p.read_bytes())['CFBundleVersion']
expected={'normal':'16','old':'17'}.get(mode,'15')
assert v==expected and "auto=true install=true" in log and "timeout" not in log, log
if mode in ('badfeed','badzip'):
 assert '3002' in log and ('found 16' in log)==(mode=='badzip'),log
elif mode=='normal':
 assert 'ready 16' in log,log
 run('codesign','--verify','--strict',app)
else:
 assert 'found 16' not in log,log
print('OK',mode,'build',v)

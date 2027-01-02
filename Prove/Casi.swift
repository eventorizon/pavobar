import AppKit

@main struct Tests {
    static func main() {
        let app=NSApplication.shared
        _=app.setActivationPolicy(.prohibited)
        let suite="PavoBar.Tests."+UUID().uuidString
        let defaults=UserDefaults(suiteName:suite)!
        var prompts=0
        func start(_ build:String,_ trusted:Bool) {
            AccessibilityPrompt.offer(build:build,defaults:defaults,trusted:{trusted},prompt:{prompts+=1})
        }
        start("7",true)
        start("",false)
        precondition(prompts==0)
        start("7",false)
        start("7",false)
        precondition(prompts==1)
        start("8",false)
        precondition(prompts==2)
        start("8",true)
        start("8",false)
        precondition(prompts==3)
        defaults.removePersistentDomain(forName:suite)
        print("OK richiesta Accessibilità simulata, rinvio, cambio build e revoca")
        verifyRouting()
        print("OK 64 combinazioni accesso, visibilità, menu, destinazione")
        let top=TopZone(.init(x:0,y:0,width:1512,height:982),664)
        let left=TopZone(.init(x:-1280,y:0,width:1280,height:768))
        let button=CGRect(x:1336,y:945,width:30,height:37)
        let line=CGRect(x:1194,y:945,width:12,height:37)
        precondition(top.holds(button) && !top.holds(CGRect(x:751,y:945,width:28,height:37)))
        precondition(TopZone.canFold(button:button,divider:line,zones:[top,left]))
        precondition(!TopZone.canFold(button:line,divider:button,zones:[top,left]))
        precondition(!TopZone.canFold(button:button,divider:CGRect(x:-168,y:744,width:20,height:24),zones:[top,left]))
        precondition(TopZone.length([top,left])>=3304)
        verifyShelfLayout()
        print("OK 1005 combinazioni griglia")
        let studio=Strip(display:.init(x:0,y:0,width:2048,height:1152))
        let laptop=Strip(display:.init(x:0,y:0,width:1512,height:982),rightWidth:664,height:37)
        let other=Strip(display:.init(x:-1280,y:0,width:1280,height:768))
        func row(_ n:UInt32,_ x:CGFloat,_ width:CGFloat=27,_ y:CGFloat=0,_ h:CGFloat=37,_ active:Bool=true,_ owner:String="Test") -> StatusWindow {
            StatusWindow(id:n,pid:1,owner:owner,frame:NSRect(x:x,y:y,width:width,height:h),shown:active)
        }
        let ws=[row(1,1450),row(2,-4319,24,0,37,false),row(3,817),row(4,848),row(5,0,30,0,37,false),row(6,11,490,0,300),row(7,1430,32,36,23),row(8,0,1512,0,982,false),row(9,-3894,5006,0,37,false),row(10,-150),row(11,1380,17,0,37,true,"Bartender 5")]
        let dividerBox=row(80,1138,18).frame
        let hidden=row(81,-2965,26,0,37,false).frame
        let exposed=row(82,1156).frame
        precondition(Position.side(hidden,row(83,-2909,4102).frame)==false)
        precondition(Position.side(exposed,dividerBox)==true && Position.side(dividerBox,dividerBox)==nil)
        precondition(Position.fits(row(81,1112,26).frame,dividerBox,strip:laptop,menuEnd:400,toBar:true))
        precondition(Position.fits(exposed,dividerBox,strip:laptop,menuEnd:400,toBar:false))
        precondition(!Position.fits(exposed,dividerBox,strip:laptop,menuEnd:400,toBar:true))
        precondition(!Position.fits(hidden,dividerBox,strip:laptop,menuEnd:400,toBar:true))
        precondition(!Position.fits(row(84,843).frame,dividerBox,strip:laptop,menuEnd:400,toBar:true))
        precondition(!Position.fits(row(85,1090).frame,dividerBox,strip:laptop,menuEnd:1100,toBar:true))
        precondition(!Position.fits(row(86,983,26,400).frame,dividerBox,strip:laptop,menuEnd:400,toBar:true))
        let topRow:[String:Any]=[kCGWindowBounds as String:exposed.dictionaryRepresentation,
            kCGWindowOwnerPID as String:pid_t(1),kCGWindowNumber as String:CGWindowID(82)]
        let probe=row(82,1156)
        var cover=topRow
        cover[kCGWindowNumber as String]=91
        let point=CGPoint(x:probe.x,y:probe.frame.midY)
        precondition(Position.exposed(probe,at:point,rows:[topRow]))
        precondition(!Position.exposed(probe,at:point,rows:[cover,topRow]))
        print("OK lati del separatore, ostacoli, notch, menu attivo e finestre sovrapposte")
        let a=locate(ws,strips:[laptop])
        precondition(a.map{$0.win.id} == [2,10,3,4,1])
        precondition(a.filter(\.inBar).map{$0.win.id} == [4,1])
        precondition(locate([row(10,-150)],strips:[studio,other]).first?.inBar == true)
        precondition(locate([row(10,1750,28,400)],strips:[studio,other]).isEmpty)
        print("OK notch, negativo, schermo secondario, divisori, finestre spurie")
        let area=NSRect(x:0,y:0,width:1512,height:905)
        let panel=Panel()
        panel.isPreview=true
        var rows=[StatusItem]()
        for n in 1...71 {
            let item=row(UInt32(n),CGFloat(n)*20)
            rows.append(StatusItem(location:Located(win:item,inBar:n>15,screen:0),process:nil,extra:nil,
                                    name:n==17 ? "Caffè Tailscale" : "Servizio "+String(n),symbol:"star"))
        }
        let simulate=NSMenu()
        var hits=[String]()
        let contents=MenuContents { intent in
            if case .grid=intent {hits.append("grid")}
            if case .consent=intent {hits.append("access")}
            if case .toggle=intent {hits.append("toggle")}
        }
        weak var retained:Choices?
        autoreleasepool {
            contents.populate(simulate,items:rows,folded:true,problem:nil,trusted:false)
            precondition(simulate.items.filter{$0.representedObject is Choices}.count==15)
            let names=simulate.items.compactMap{ ($0.representedObject as? Choices)?.item.name }
            precondition(names.first=="Servizio 1" && names[1]=="Servizio 2" && names.last=="Servizio 15")
            precondition(simulate.items.first{$0.title=="Visibili nella barra"}?.submenu?.items.count==56)
            precondition(simulate.items.filter{$0.representedObject is Choices}.allSatisfy{$0.isEnabled && $0.submenu?.delegate != nil})
            precondition(simulate.items.first{$0.title=="Barra compatta"}?.state == .on)
            for label in ["Abilita i menu…","Cerca nelle icone…","Barra compatta"] {
                simulate.performActionForItem(at:simulate.indexOfItem(withTitle:label))
            }
            precondition(hits==["access","grid","toggle"])
            retained=simulate.items.first{$0.representedObject is Choices}?.representedObject as? Choices
            precondition(retained != nil)
            contents.populate(simulate,items:[],folded:false,problem:"Avviso",trusted:true)
        }
        precondition(retained==nil && simulate.items.first?.title=="Avviso")
        precondition(simulate.items.first{$0.title=="Barra compatta"}?.state == .off)
        precondition(simulate.indexOfItem(withTitle:"Abilita i menu…")==(-1))
        for (status,title,mark) in [(Startup.enabled,"Apri al login",NSControl.StateValue.on),(.disabled,"Apri al login",.off),(.approval,"Autorizza l’avvio al login…",.mixed),(.manual,"Apri al login…",.off)] {
            contents.populate(simulate,items:[],folded:true,problem:nil,trusted:true,startup:status)
            precondition(simulate.item(withTitle:title)?.state==mark)
        }
        print("OK quattro stati simulati del login senza modificarli")
        print("OK menu con 71 icone, 15 raccolte, 56 in barra, consenso, chiusura e rilascio")
        panel.items=rows
        panel.prepare(frame:area,count:rows.count)
        panel.rebuild()
        precondition(panel.tiles.count==71 && panel.layout.visibleRows==5)
        precondition(panel.tiles.allSatisfy{panel.doc.bounds.contains($0.frame)})
        panel.step(-1)
        precondition(panel.selected==70)
        precondition(panel.tiles[70].frame.intersects(panel.doc.visibleRect))
        panel.search.stringValue="caffe tail"
        panel.rebuild()
        precondition(panel.tiles.count==1 && panel.tiles[0].item.key==17 && panel.selected==nil)
        panel.search.stringValue="FUORI BARRA";panel.rebuild()
        precondition(panel.tiles.count==15)
        panel.search.stringValue="nessunarisposta";panel.rebuild()
        precondition(panel.tiles.isEmpty)
        panel.step(1)
        precondition(panel.selected==nil)
        print("OK 71 elementi, scorrimento, tastiera, ricerca, accenti, vuoto")
        let baseline = Inventory.list(NSScreen.screens.map(Strip.forScreen),trusted:false)
        let trusted = AXIsProcessTrusted()
        let final = Inventory.list(NSScreen.screens.map(Strip.forScreen),trusted:trusted)
        precondition(!final.isEmpty)
        let keys=Set(final.map(\.key))
        precondition(keys.count==final.count)
        print("Inventario prima",baseline.count,"dopo",final.count,"fuori",final.filter(\.outside).count,"AX",trusted)
        panel.items=final
        panel.search.stringValue=""
        panel.prepare(frame:area,count:final.count)
        panel.rebuild()
        precondition(panel.tiles.count==final.count)
        precondition(panel.tiles.allSatisfy{$0.item.graphic(36)?.isValid==true})
        precondition(panel.tiles.allSatisfy{ $0.item.name.count > 0 })
        let t=panel.tiles[0]
        precondition(t.hitTest(NSPoint(x:t.frame.midX,y:t.frame.midY))===t)
        print("OK griglia locale, icone, nomi, bersagli univoci e puntatore")
    }
}

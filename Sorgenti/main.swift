import AppKit

// Da LaunchServices, --verifica controlla il consenso effettivo dell'app e
// costruisce gli stessi menu senza installare un secondo pulsante o premere voci.
private func verify() -> Never {
    guard let screen=NSScreen.screens.first else {exit(3)}
    let start=ProcessInfo.processInfo.systemUptime
    let access=AXIsProcessTrusted()
    let screens=NSScreen.screens.map(Strip.forScreen)
    let list=Inventory.list(screens,trusted:access,light:true)
    let menu=NSMenu()
    MenuContents { _ in exit(7) }.populate(menu,items:list,folded:false,problem:nil,trusted:access,startup:Resident.startupStatus)
    func entries(_ menu:NSMenu) -> [(Choices, NSMenu)] {
        var result=[(Choices,NSMenu)]()
        for row in menu.items {
            guard let sub=row.submenu else {continue}
            if let c=row.representedObject as? Choices {result.append((c,sub))}
            else {result+=entries(sub)}
        }
        return result
    }
    let rows=entries(menu)
    let milliseconds=Int((ProcessInfo.processInfo.systemUptime-start)*1000)
    print("PavoBar · elementi",list.count,"· raccolti",list.filter(\.outside).count,
          "· sottomenu",rows.count,"· Accessibilità",access,"· menu",milliseconds,"ms")
    guard rows.count==list.count,Set(rows.map{$0.0.item.key})==Set(list.map(\.key)),!rows.isEmpty else { exit(4) }
    if let status=Resident.startupStatus {
        print("Login",status.title,"· voce disponibile",menu.item(withTitle:status.title)?.isEnabled == true)
    }
    for (choices,menu) in rows where choices.item.isTailscale {
        menu.delegate?.menuNeedsUpdate?(menu)
        print("Tailscale · raccolta",choices.item.outside,"· abbinata",choices.matched,
              "· voci",choices.mirrored,"· finestra",choices.hasWindow)
    }
    // Solo geometria, mai titolo, comandi dell'app in uso o contenuto dei documenti.
    let strip=Strip.forScreen(screen)
    let ext=list.filter{!$0.outside && $0.location.screen==0}.map{$0.window.frame.minX}.min() ?? strip.display.maxX
    let buttons=StatusWindow.read().filter { $0.shown && $0.frame.width<100 && $0.frame.width>15 &&
        NSRunningApplication(processIdentifier:$0.pid)?.bundleIdentifier=="it.lucademarini.ventaglio" }
    let button=buttons.first?.frame.minX ?? strip.display.maxX
    let edge=min(ext,button)
    print("Lato utile",Int(strip.right.minX),"· prima icona",Int(edge),"· pulsante",buttons.isEmpty ? "assente" : String(Int(button)))
    if access, let current=NSWorkspace.shared.frontmostApplication {
        let handle=AXUIElementCreateApplication(current.processIdentifier)
        AXUIElementSetMessagingTimeout(handle,0.18)
        if let source=AX.read(handle,kAXMenuBarAttribute),CFGetTypeID(source)==AXUIElementGetTypeID() {
            let rects=AX.childList(source as! AXUIElement,limit:64).compactMap(AX.rect)
            if let end=rects.filter({$0.minX>=strip.display.minX && $0.maxX<=strip.display.maxX && $0.minY<=6 && $0.minY >= -6}).map(\.maxX).max() {
                print("Menu attivo · fine",Int(end),"· distanza dalle altre icone",Int(edge-end))
            }
        }
    }
    let full=Inventory.list(screens,trusted:access)
    let p=Panel()
    p.isPreview=true
    p.prepare(frame:screen.visibleFrame,count:full.count)
    p.items=full;p.trusted=access;p.rebuild()
    p.main.layoutSubtreeIfNeeded()
    guard p.tiles.count==full.count,Set(full.map(\.key)).count==full.count,
          p.tiles.allSatisfy({p.doc.bounds.contains($0.frame)}),screen.visibleFrame.contains(p.win.frame) else { exit(5) }
    let names=["Batteria","Wi-Fi","Orologio","Centro di Controllo"]
    let visible=full.filter { !$0.outside && $0.system && names.contains($0.name) }.map(\.name)
    if !visible.isEmpty { print("Controlli visibili",visible.joined(separator:", ")) }
    print("Griglia",p.layout.columns,"×",p.layout.visibleRows,"· abbinati",full.filter{$0.extra != nil}.count)
    fflush(stdout)
    exit(0)
}

final class PavoBar:NSObject,NSApplicationDelegate {
    private var resident:Resident?
    func applicationDidFinishLaunching(_ notification:Notification) {
        if verifying { verify() }
        resident=Resident(fold:Fold())
        AccessibilityPrompt.onLaunch()
        #if PAVOBAR_SPARKLE
        let updates=Updates()
        resident?.updates=updates
        updates.start()
        #endif
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        resident?.reopen()
        return false
    }
    func applicationDidChangeScreenParameters(_ notification:Notification) { resident?.changedScreen() }
    func applicationDidResignActive(_ notification:Notification) { resident?.resign() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification:Notification) { resident?.stop() }
}

let app=NSApplication.shared
let verifying=CommandLine.arguments.contains("--verifica")
_=app.setActivationPolicy(verifying ? .prohibited : .accessory)
let delegate=PavoBar()
app.delegate=delegate
app.run()

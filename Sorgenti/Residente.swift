import AppKit
import ServiceManagement

// L'unica istanza residente conserva pulsante e separatore. I modelli AX,
// i menu delle altre app e la griglia si creano solo su richiesta.
final class Resident:NSObject,NSMenuDelegate {
    #if PAVOBAR_SPARKLE
    var updates:Updates?
    #endif
    private let fold:Fold
    private let menu=NSMenu(title:"PavoBar")
    private var grid:Panel?
    private var arrow:Marker?
    private var menuOpen=false
    private var stopped=false
    private var displayGeometry=[CGRect]()
    private var generation=0
    private var inDialog=false
    private var message:String?
    init(fold:Fold) {
        self.fold=fold
        super.init()
        menu.autoenablesItems=false
        menu.heading("PavoBar")
        menu.delegate=self
        fold.button.menu=menu
        displayGeometry=NSScreen.screens.map(\.frame)
        fold.arrange()
    }
    func changedScreen() {
        let new=NSScreen.screens.map(\.frame)
        if new != displayGeometry {
            displayGeometry=new
            fold.arrange()
            grid?.refresh()
        }
    }
    func stop() {
        guard !stopped else {return}
        stopped=true
        menu.cancelTracking()
        grid?.close()
        arrow?.orderOut(nil)
        fold.stop()
    }
    func reopen() {
        guard !menuOpen && !stopped && !inDialog else {return}
        if let g=grid {g.close()}
        if let b=fold.button.button,let r=b.window?.frame, TopZone.screens().contains(where:{$0.holds(r)}) {
            b.performClick(nil)
        } else if let screen=NSScreen.main {
            let at=CGPoint(x:screen.visibleFrame.maxX-270,y:screen.visibleFrame.maxY-8)
            menu.popUp(positioning:nil,at:at,in:nil)
        }
    }
    func menuNeedsUpdate(_ requested:NSMenu) {
        guard requested===menu,!stopped else {return}
        let trusted=AXIsProcessTrusted()
        let items=Inventory.list(NSScreen.screens.map(Strip.forScreen),trusted:trusted,light:true)
        let contents=MenuContents { [weak self] intent in self?.receive(intent) }
        #if PAVOBAR_SPARKLE
        contents.updates=updates
        #endif
        contents.dividerID=fold.dividerID
        contents.populate(menu,items:items,folded:fold.folded,problem:message ?? fold.problem,trusted:trusted,startup:Self.startupStatus)
        message=nil
    }
    func menuWillOpen(_ sender:NSMenu) {
        if sender===menu { generation += 1; menuOpen=true }
    }
    func menuDidClose(_ sender:NSMenu) {
        guard sender===menu else {return}
        menuOpen=false
        let tick=generation
        DispatchQueue.main.asyncAfter(deadline:.now()+0.3) { [weak self] in
            guard let s=self,s.generation==tick,!s.menuOpen else {return}
            s.menu.removeAllItems()
            s.menu.heading("PavoBar")
        }
    }
    func receive(_ intent:Intent) {
        // AppKit chiude il proprio menu prima di passare il comando ad altre app.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.10) { [weak self] in
            guard let s=self,!s.stopped else {return}
            s.run(intent)
        }
    }
    private func feedback(_ text:String) {
        if let p=grid {p.note(text);return}
        message=text
        reopen()
    }
    private func run(_ intent:Intent) {
        guard !fold.busy else {return}
        switch intent {
        case .position(let item,let pin):
            grid?.close()
            fold.move(item,toBar:pin) { [weak self] error in
                if let error {self?.feedback(error)}
                else if pin {self?.run(.indicate(item))}
                else if self?.fold.requested==false {self?.feedback("Icona raccolta. Attiva Barra compatta per nasconderla.")}
            }
        case .grid: showGrid()
        case .quit: NSApp.terminate(nil)
        case .toggle: fold.change(!fold.folded)
        case .startup: toggleStartup()
        case .leaveDivider: fold.change(false); help()
        case .help: help()
        case .consent: request()
        case .update: if let p=grid { p.refresh() } else { reopen() }
        case .indicate(let item):
            guard let w=Target.visible(item) else {feedback("L’icona è fuori barra.");return}
            arrow?.orderOut(nil)
            let marker=Marker(at:w.frame)
            arrow=marker
            marker.orderFront(nil)
            DispatchQueue.main.asyncAfter(deadline:.now()+2.8) { [weak self,weak marker] in
                guard let s=self,let m=marker,s.arrow===m else {return}
                m.orderOut(nil);s.arrow=nil
            }
        case .open(let item): launch(item)
        case .settings:
            if let url=URL(string:"x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        case .control:
            let all=Inventory.list(NSScreen.screens.map(Strip.forScreen),trusted:AXIsProcessTrusted(),light:true)
            if let button=all.first(where:{!$0.outside && $0.extra?.identifier=="com.apple.menuextra.controlcenter"}) {
                run(.original(button))
            } else { feedback("Centro di Controllo non disponibile.") }
        case .original(let item):
            guard Target.visible(item) != nil,case .matched(let e)=Target.resolve(item) else {
                feedback("Il pannello non ha un punto visibile nella barra.");return
            }
            grid?.close()
            let result=Target.press(e)
            if result != .success && result != .cannotComplete { feedback("Pannello non disponibile.") }
        case .execute(let item,let e,let title):
            guard Target.locateAgain(item) != nil,AccessibleMenu.confirmed(e,title:title,pid:item.window.pid) else {
                feedback("Il menu è cambiato. Scegli di nuovo.");return
            }
            grid?.close()
            let result=Target.press(e)
            if result != .success && result != .cannotComplete { feedback("Comando non disponibile.") }
        }
    }
    private func launch(_ item:StatusItem) {
        guard let app=item.process, !app.isTerminated,!item.system,
              let source=app.bundleURL,source.pathExtension=="app" else {
            feedback("L’app non è più disponibile.");return
        }
        let snitch = app.bundleIdentifier=="at.obdev.littlesnitch.agent" ? NSWorkspace.shared.urlForApplication(withBundleIdentifier:"at.obdev.littlesnitch") : nil
        let config=NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance=false
        config.addsToRecentItems=false
        config.promptsUserIfNeeded=false
        grid?.close()
        NSWorkspace.shared.openApplication(at:snitch ?? source,configuration:config) { [weak self] application,error in
            DispatchQueue.main.async {
                if error != nil || application == nil { self?.feedback("Impossibile aprire l’app.") }
            }
        }
    }
    static var startupStatus:Startup? {
        guard Bundle.main.bundleIdentifier == "it.lucademarini.ventaglio" else {return nil}
        switch SMAppService.mainApp.status {
        case .enabled: return .enabled
        case .requiresApproval: return .approval
        case .notRegistered: return .disabled
        case .notFound: return .manual
        @unknown default:return .manual
        }
    }
    private func startupHelp() {
        inDialog=true
        defer {inDialog=false}
        let sheet=NSAlert()
        sheet.messageText="Apri PavoBar al login"
        sheet.informativeText="In Impostazioni di Sistema, nella sezione Apri al login, premi + e seleziona PavoBar nella cartella Applicazioni del tuo utente. Per raggiungerla puoi premere ⇧⌘G e scrivere ~/Applications. Se PavoBar è già presente, non aggiungerla di nuovo. Per disattivarla, selezionala e premi −."
        sheet.addButton(withTitle:"Apri Impostazioni")
        sheet.addButton(withTitle:"Annulla")
        if sheet.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
    }
    private func toggleStartup() {
        // Solo una scelta esplicita, senza helper, processi privilegiati o scritture nelle preferenze altrui.
        let service=SMAppService.mainApp
        do {
            switch Self.startupStatus {
            case .enabled: try service.unregister()
            case .disabled: try service.register()
            case .approval: SMAppService.openSystemSettingsLoginItems();return
            case .manual: startupHelp();return
            case nil: feedback("Avvio al login non disponibile.");return
            }
            if Self.startupStatus == .approval { SMAppService.openSystemSettingsLoginItems() }
            else if Self.startupStatus == .manual { startupHelp() }
        } catch { startupHelp() }
    }
    private func request() {
        if AXIsProcessTrusted() { grid?.refresh();return }
        inDialog=true
        defer{inDialog=false}
        let dialog=NSAlert()
        dialog.messageText="Abilita i menu delle app"
        dialog.informativeText="PavoBar usa Accessibilità per leggere i menu delle app e spostare le icone che scegli. Puoi continuare con funzioni ridotte.\n\nSe non compare la richiesta di macOS, apri Impostazioni e attiva PavoBar. Se dopo un aggiornamento è già attiva ma i comandi mancano, rimuovi solo la vecchia voce con − e aggiungi la copia corrente con +. Poi riapri il menu del pavone."
        dialog.addButton(withTitle:"Richiedi accesso")
        dialog.addButton(withTitle:"Apri Impostazioni")
        dialog.addButton(withTitle:"Più tardi")
        let answer=dialog.runModal()
        if answer == .alertFirstButtonReturn {
            AccessibilityPrompt.systemRequest()
        } else if answer == .alertSecondButtonReturn, let u=URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(u)
        }
    }
    private func help() {
        inDialog=true
        defer {inDialog=false}
        let alert=NSAlert()
        alert.messageText="Le icone di PavoBar"
        alert.informativeText="Fai clic sulla coda del pavone e porta il puntatore sul nome di un’app. I comandi disponibili si aprono accanto al nome. Alcune app permettono solo di aprire la finestra principale.\n\nScegli «Mantieni nella barra» nel sottomenu dell’app. Per annullare, cerca l’app in «Visibili nella barra» e scegli «Raccogli nel pavone».\n\nSe non c’è spazio o l’app impedisce lo spostamento, disattiva «Barra compatta». Con ⌘ trascina l’icona a destra della linea, oppure sposta la linea. Lasciala a sinistra di PavoBar. Poi riattiva «Barra compatta».\n\n«Cerca nelle icone» apre la griglia. Esc chiude la griglia. «Esci da PavoBar» restituisce lo spazio a macOS."
        alert.addButton(withTitle:"Ho capito")
        alert.runModal()
    }
    private func showGrid() {
        guard grid==nil else {return}
        let p=Panel()
        p.dividerID=fold.dividerID
        grid=p
        p.onDismiss={ [weak self] in self?.grid=nil }
        p.onIntent={ [weak self] intent in self?.receive(intent) }
        p.installKeys()
        p.refresh()
        // Solo il comando esplicito di ricerca richiede l'attivazione.
        NSApp.activate(ignoringOtherApps:true)
        p.win.makeKeyAndOrderFront(nil)
        p.win.makeFirstResponder(p.search)
    }
    func resign() { if !inDialog {grid?.checkFocus()} }
}

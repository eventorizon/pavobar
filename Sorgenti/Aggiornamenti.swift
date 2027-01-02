#if PAVOBAR_SPARKLE
import AppKit
import Sparkle

// La diagnostica --verifica e le prove dei menu non avviano Sparkle.
final class Updates: NSObject, SPUStandardUserDriverDelegate {
    private var ready:String?
    private lazy var controller=SPUStandardUpdaterController(startingUpdater:true,updaterDelegate:nil,userDriverDelegate:self)
    var supportsGentleScheduledUpdateReminders:Bool { true }
    func start() { _=controller }
    func standardUserDriverShouldHandleShowingScheduledUpdate(_ update:SUAppcastItem, andInImmediateFocus immediateFocus:Bool)->Bool {false}
    func standardUserDriverWillHandleShowingUpdate(_ handled:Bool,forUpdate update:SUAppcastItem,state:SPUUserUpdateState) {
        if !handled { ready=update.displayVersionString }
    }
    func standardUserDriverDidReceiveUserAttention(forUpdate update:SUAppcastItem) {ready=nil}
    func standardUserDriverWillFinishUpdateSession() {ready=nil}
    func add(to menu:NSMenu) {
        let version=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? ""
        let item=menu.addItem(withTitle:ready.map{"PavoBar "+$0+" disponibile"} ?? "Aggiornamenti",action:nil,keyEquivalent:"")
        item.image=smallSymbol(ready == nil ? "arrow.triangle.2.circlepath" : "arrow.down.circle.fill")
        let m=NSMenu(title:"Aggiornamenti")
        item.submenu=m
        m.autoenablesItems=false
        m.heading("PavoBar "+version)
        let updater=controller.updater
        let check=m.operation(ready==nil ? "Cerca aggiornamenti…" : "Mostra aggiornamento…",sign:"arrow.clockwise") { [weak self] in
            self?.controller.checkForUpdates(nil)
        }
        check.isEnabled=updater.canCheckForUpdates || ready != nil
        let toggle=m.operation("Aggiornamenti automatici") { [weak self] in
            guard let u=self?.controller.updater else {return}
            let enable = !(u.automaticallyChecksForUpdates && u.automaticallyDownloadsUpdates)
            u.automaticallyDownloadsUpdates=enable
            u.automaticallyChecksForUpdates=enable
        }
        toggle.state=updater.automaticallyChecksForUpdates && updater.automaticallyDownloadsUpdates ? .on : .off
        if let date=updater.lastUpdateCheckDate {
            m.heading("Ultima verifica "+DateFormatter.localizedString(from:date,dateStyle:.short,timeStyle:.short))
        }
    }
}
#endif

import AppKit
import Sparkle
let build=Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as! String
func log(_ event:String) {
    print("Probe",build,event)
    fflush(stdout)
}
final class Test:NSObject,NSApplicationDelegate,SPUUpdaterDelegate,SPUStandardUserDriverDelegate {
    var controller:SPUStandardUpdaterController!
    var supportsGentleScheduledUpdateReminders:Bool {true}
    func applicationDidFinishLaunching(_ n:Notification) {
        log("start")
        if build=="16" {exit(0)}
        controller=SPUStandardUpdaterController(startingUpdater:true,updaterDelegate:self,userDriverDelegate:self)
        log("auto=\(controller.updater.automaticallyChecksForUpdates) install=\(controller.updater.automaticallyDownloadsUpdates)")
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
            if !self.controller.updater.sessionInProgress { self.controller.updater.checkForUpdatesInBackground() }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+24){ log("timeout");exit(7) }
    }
    func updater(_ updater:SPUUpdater,didFindValidUpdate item:SUAppcastItem){log("found "+item.versionString)}
    func updater(_ updater:SPUUpdater, didAbortWithError error:Error){log("abort \(error as NSError)");exit(2)}
    func updater(_ updater:SPUUpdater,willInstallUpdateOnQuit item:SUAppcastItem,immediateInstallationBlock install:@escaping () -> Void)->Bool{
        log("ready "+item.versionString)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.8){NSApp.terminate(nil)}
        return false
    }
    func standardUserDriverShouldHandleShowingScheduledUpdate(_ update:SUAppcastItem,andInImmediateFocus focus:Bool)->Bool {false}
    func standardUserDriverWillHandleShowingUpdate(_ handled:Bool,forUpdate update:SUAppcastItem,state:SPUUserUpdateState){log("offer \(handled)");if !handled {DispatchQueue.main.asyncAfter(deadline:.now()+0.2){NSApp.terminate(nil)}}}
}
let app=NSApplication.shared
let delegate=Test()
app.delegate=delegate
app.setActivationPolicy(.accessory)
app.run()

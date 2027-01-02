import AppKit

// Il consenso è di macOS. Salviamo solo la versione per cui abbiamo già
// presentato la richiesta. L'esito reale va riletto a ogni apertura del menu.
enum AccessibilityPrompt {
    static func offer(build:String, defaults:UserDefaults, trusted:()->Bool, prompt:()->Void) {
        let key="PavoBarAccessibilityOfferBuild"
        if trusted() {
            if defaults.object(forKey:key) != nil {defaults.removeObject(forKey:key)}
            return
        }
        guard !build.isEmpty,defaults.string(forKey:key) != build else {return}
        defaults.set(build,forKey:key)
        prompt()
    }
    static func systemRequest() {
        let key=kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        // La risposta immediata è lo stato precedente alla scelta dell'utente.
        _=AXIsProcessTrustedWithOptions([key:true] as CFDictionary)
    }
    static func onLaunch() {
        guard Bundle.main.bundleIdentifier == "it.lucademarini.ventaglio",
              let version=Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String else {return}
        offer(build:version,defaults:.standard,trusted:{ AXIsProcessTrusted() },prompt:systemRequest)
    }
}

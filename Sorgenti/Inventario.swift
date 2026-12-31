import AppKit
import ApplicationServices

// Coordinate globali di Core Graphics (origine in alto a sinistra sul primo schermo).
struct Strip {
    let display: CGRect
    let right: CGRect
    let hasCutout: Bool
    init(display: CGRect, rightWidth: CGFloat? = nil, height: CGFloat = 24) {
        self.display = display
        hasCutout = rightWidth != nil
        let w = rightWidth ?? display.width
        right = CGRect(x: display.maxX - w, y: display.minY, width: w, height: height)
    }
    static func forScreen(_ screen: NSScreen) -> Strip {
        let display = CGDisplayBounds((screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? CGMainDisplayID())
        let w = screen.auxiliaryTopRightArea?.width
        return Strip(display: display, rightWidth: (w ?? 0) > 0 ? w : nil,
                     height: max(24, NSStatusBar.system.thickness, screen.safeAreaInsets.top))
    }
    func passes(_ frame: CGRect) -> Bool {
        abs(frame.minY - display.minY) <= 6 && frame.width >= 6 && frame.width <= min(600, display.width / 2)
        && frame.height >= 12 && frame.height <= max(48, right.height + 8)
    }
}

struct StatusWindow {
    let id: CGWindowID
    let pid: pid_t
    let owner: String
    let frame: CGRect
    let shown: Bool
    var systemHint: String = ""
    var x: CGFloat { frame.midX }
    static func read() -> [StatusWindow] {
        let rows = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String:Any]] ?? []
        let layer = Int(CGWindowLevelForKey(.statusWindow))
        return rows.compactMap { row in
            guard row[kCGWindowLayer as String] as? Int == layer,
                  let id = row[kCGWindowNumber as String] as? CGWindowID,
                  let pid = row[kCGWindowOwnerPID as String] as? pid_t, pid > 0,
                  let value = row[kCGWindowBounds as String] as? [String:Any],
                  let frame = CGRect(dictionaryRepresentation:value as CFDictionary) else { return nil }
            let owner = row[kCGWindowOwnerName as String] as? String ?? ""
            var w = StatusWindow(id:id, pid:pid, owner:owner, frame:frame,
                                 shown:row[kCGWindowIsOnscreen as String] as? Bool ?? false)
            // Alcuni macOS allegano un nome pubblico all'elemento di sistema.
            // Conserviamo solo identificatori esatti in una lista chiusa.
            if let raw=row[kCGWindowName as String] as? String {
                let key=raw.lowercased().split(separator:".").first.map(String.init) ?? ""
                if Inventory.signs[key] != nil { w.systemHint=key }
            }
            return w
        }
    }
}

struct Located {
    let win: StatusWindow
    let inBar: Bool
    let screen: Int
}

// Uno spazio a x=0 può essere un segnaposto. Una coordinata negativa, da sola,
// non distingue un'icona nascosta da un'icona sul monitor alla sinistra del Mac.
func locate(_ windows: [StatusWindow], strips: [Strip]) -> [Located] {
    var found = [Located]()
    for w in windows {
        guard let first = strips.firstIndex(where: { $0.passes(w.frame) }) else { continue }
        let d = strips.firstIndex { $0.passes(w.frame) && $0.display.minX <= w.x && w.x < $0.display.maxX }
        if !w.shown && w.frame.minX == 0 { continue }
        let idx = d ?? first, bar = strips[idx]
        let inBar = w.shown && d != nil && (!bar.hasCutout || w.frame.minX >= bar.right.minX - 1)
        // I divisori di Bartender sono finestre di stato, ma non comandi.
        if w.owner.hasPrefix("Bartender") && (!inBar || w.frame.width < 21) { continue }
        found.append(Located(win:w, inBar:inBar, screen:idx))
    }
    return found.sorted { l,r in
        if l.inBar != r.inBar { return !l.inBar }
        if l.screen != r.screen { return l.screen < r.screen }
        if l.win.x != r.win.x { return l.win.x < r.win.x }
        return l.win.id < r.win.id
    }
}

enum AX {
    static func read(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element,key as CFString,&result) == .success else { return nil }
        return result
    }
    static func childList(_ e: AXUIElement, limit: Int = 128) -> [AXUIElement] {
        var result: CFArray?
        guard AXUIElementCopyAttributeValues(e,kAXChildrenAttribute as CFString,0,limit,&result) == .success else { return [] }
        return result as? [AXUIElement] ?? []
    }
    static func actions(_ e: AXUIElement) -> [String] {
        var names: CFArray?
        guard AXUIElementCopyActionNames(e,&names) == .success else { return [] }
        return names as? [String] ?? []
    }
    static func rect(_ e: AXUIElement) -> CGRect? {
        var p = CGPoint.zero, size = CGSize.zero
        guard let o = read(e,kAXPositionAttribute), let s = read(e,kAXSizeAttribute),
              CFGetTypeID(o) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID(),
              AXValueGetValue(o as! AXValue,.cgPoint,&p), AXValueGetValue(s as! AXValue,.cgSize,&size) else { return nil }
        return CGRect(origin:p, size:size)
    }
    static func bar(_ pid: pid_t) -> [Extra] {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app,0.18)
        guard let b = read(app,kAXExtrasMenuBarAttribute), CFGetTypeID(b) == AXUIElementGetTypeID() else { return [] }
        return childList(b as! AXUIElement).compactMap { item in
            AXUIElementSetMessagingTimeout(item,0.18)
            guard let box = rect(item), box.height > 0, box.width > 0 else { return nil }
            return Extra(element:item, rect:box, identifier:read(item,kAXIdentifierAttribute) as? String ?? "")
        }
    }
    static func match(_ w: StatusWindow, in extras: [Extra]) -> Extra? {
        let choices = extras.filter { $0.matches(w) }
        return choices.count == 1 ? choices.first : nil
    }
    static func menu(_ item: AXUIElement) -> AXUIElement? {
        childList(item,limit:8).first { (read($0,kAXRoleAttribute) as? String) == kAXMenuRole }
    }
}
struct Extra {
    let element: AXUIElement
    let rect: CGRect
    let identifier: String
    func matches(_ w: StatusWindow) -> Bool {
        abs(rect.midX-w.frame.midX) < 6 && abs(rect.midY-w.frame.midY) < 6
    }
}
struct StatusItem {
    let location: Located
    let process: NSRunningApplication?
    let extra: Extra?
    var name: String
    var symbol: String?
    var window: StatusWindow { location.win }
    var outside: Bool { !location.inBar }
    var key: CGWindowID { window.id }
    var appName: String { process?.localizedName ?? window.owner }
    var subtitle: String { outside ? "Fuori barra" : "In barra" }
    var searchString: String { name + " " + appName + " " + subtitle + " " + (extra?.identifier ?? "") }
    var system: Bool {
        let bundle = process?.bundleIdentifier ?? ""
        return ["com.apple.controlcenter","com.apple.systemuiserver","com.apple.TextInputMenuAgent","com.apple.Spotlight"].contains(bundle)
    }
    func graphic(_ points: CGFloat) -> NSImage? {
        let size = NSSize(width:points,height:points)
        if let symbol, let image = NSImage(systemSymbolName:symbol,accessibilityDescription:name) {
            return image.withSymbolConfiguration(.init(pointSize:points*0.68,weight:.medium))
        }
        // Un'icona LaunchServices può essere temporaneamente senza rappresentazione
        // su una sessione appena aperta. Per i bundle che la dichiarano, leggere la
        // risorsa .icns locale, senza caricare codice o seguire percorsi arbitrari.
        if let appURL=process?.bundleURL,appURL.isFileURL,
           let bundle=Bundle(url:appURL),
           let iconFile=bundle.object(forInfoDictionaryKey:"CFBundleIconFile") as? String,
           !iconFile.isEmpty, !iconFile.contains("/"), iconFile != "..",
           let url=bundle.url(forResource:(iconFile as NSString).deletingPathExtension,withExtension:"icns"),
           let icon=NSImage(contentsOf:url), icon.isValid {
            icon.size=size
            return icon
        }
        let icon = (process?.bundleURL.map { NSWorkspace.shared.icon(forFile:$0.path) } ?? process?.icon)?.copy() as? NSImage
        icon?.size = size
        return icon ?? NSImage(systemSymbolName:"menubar.rectangle",accessibilityDescription:name)
    }
    func matches(_ query: String) -> Bool {
        query.split(whereSeparator: { $0.isWhitespace }).allSatisfy {
            searchString.range(of:String($0),options:[.caseInsensitive,.diacriticInsensitive]) != nil
        }
    }
}

enum Inventory {
    static let signs: [String:(String,String)] = [
        "bentobox":("Centro di Controllo","switch.2"), "audiovideomodule":("Audio e video","video"),
        "timemachinemenuextra":("Time Machine","clock.arrow.circlepath"), "donotdisturb":("Full immersion","moon"),
        "wifi":("Wi-Fi","wifi"), "bluetooth":("Bluetooth","wave.3.right"),
        "battery":("Batteria","battery.75"),"clock":("Orologio","clock"),
        "controlcenter":("Centro di Controllo","switch.2"), "sound":("Volume","speaker.wave.2"),
        "audio":("Volume","speaker.wave.2"),"audiovideo":("Audio e video","video"),
        "display":("Schermo","display"), "screenmirroring":("Duplicazione","rectangle.on.rectangle"),
        "nowplaying":("In riproduzione","play.circle"),"focus":("Full immersion","moon"),
        "focusmodes":("Full immersion","moon"),"shortcuts":("Comandi Rapidi","square.stack.3d.up"),
        "airdrop":("AirDrop","airplayaudio"),"timemachine":("Time Machine","clock.arrow.circlepath"),
        "time-machine":("Time Machine","clock.arrow.circlepath"), "user":("Utente","person.circle"),
        "vpn":("VPN","lock.shield"), "siri":("Siri","waveform.circle"), "spotlight":("Spotlight","magnifyingglass"),
        "accessibility":("Accessibilità","accessibility"), "keyboardbrightness":("Tastiera","keyboard"),
        "hearing":("Udito","ear"), "fastuserswitching":("Utente","person.circle")
    ]
    static func label(_ app: NSRunningApplication?, _ w: StatusWindow, _ extra: Extra?) -> (String,String?) {
        let id = app?.bundleIdentifier ?? ""
        let original = app?.localizedName ?? w.owner
        switch id {
        case "com.apple.TextInputMenuAgent": return ("Tastiera","keyboard")
        case "com.apple.Spotlight": return ("Spotlight","magnifyingglass")
        case "com.apple.controlcenter","com.apple.systemuiserver":
            if let key = extra?.identifier.split(separator:".").last?.lowercased(), let sign = signs[key] { return sign }
            if let sign = signs[w.systemHint] { return sign }
            if let extra, let d = AX.read(extra.element,kAXDescriptionAttribute) as? String,
               let short = d.split(separator:",").first, short.count < 30, !short.isEmpty {
                return (String(short),"menubar.rectangle")
            }
            return (id == "com.apple.systemuiserver" ? "Sistema" : "Controllo","slider.horizontal.3")
        case "com.wacom.wacomtablet":return ("Wacom",nil)
        case "at.obdev.littlesnitch.agent":return ("Little Snitch",nil)
        case "com.macpaw.CleanMyMac4.Menu":return ("CleanMyMac",nil)
        case "com.p5sys.jump.connect":return ("Jump Desktop",nil)
        default:return (original.isEmpty ? "Icona" : original,nil)
        }
    }
    static func list(_ strips: [Strip], trusted: Bool, light: Bool=false) -> [StatusItem] {
        let located = locate(StatusWindow.read().filter { $0.pid != getpid() },strips:strips)
        var cache = [pid_t:[Extra]]()
        var items = [StatusItem]()
        for l in located {
            let w = l.win
            let app = NSRunningApplication(processIdentifier:w.pid)
            if app?.bundleIdentifier=="it.lucademarini.ventaglio" { continue }
            if trusted && (!light || app?.bundleIdentifier=="com.apple.controlcenter" || app?.bundleIdentifier=="com.apple.systemuiserver") && cache[w.pid] == nil { cache[w.pid] = AX.bar(w.pid) }
            let extra = AX.match(w,in:cache[w.pid] ?? [])
            let (name,symbol) = label(app,w,extra)
            items.append(StatusItem(location:l,process:app,extra:extra,name:name,symbol:symbol))
        }
        let counts = Dictionary(grouping:items,by:{$0.name}).mapValues(\.count)
        var numbers = [String:Int]()
        for i in items.indices {
            let name = items[i].name
            if (counts[name] ?? 0) > 1 {
                numbers[name,default:0] += 1
                let n = numbers[name] ?? 1
                items[i].name = name + " " + String(n)
                if name == "Controllo" && n <= 50 { items[i].symbol = String(n)+".circle" }
            }
        }
        return items
    }
}

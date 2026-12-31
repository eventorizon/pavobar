import AppKit
import ApplicationServices

enum TargetState {
    case moved, missingAccess, cannotPress, matched(AXUIElement)
}

// Identità convalidata di nuovo al clic. Mai generare clic alle coordinate di
// una finestra sparita o sostituita, nemmeno se era l'unica di quell'app.
enum Target {
    static func locateAgain(_ item: StatusItem) -> StatusWindow? {
        guard item.process?.isTerminated != true else { return nil }
        return StatusWindow.read().first { $0.id == item.key && $0.pid == item.window.pid }
    }
    static func visible(_ item:StatusItem) -> StatusWindow? {
        guard let w=locateAgain(item),locate([w],strips:NSScreen.screens.map(Strip.forScreen)).first?.inBar==true else { return nil }
        return w
    }
    static func resolve(_ item: StatusItem) -> TargetState {
        guard AXIsProcessTrusted() else { return .missingAccess }
        guard let w = locateAgain(item) else { return .moved }
        guard let e = AX.match(w,in:AX.bar(w.pid)) else { return .cannotPress }
        if let old = item.extra, !old.identifier.isEmpty, old.identifier != e.identifier { return .moved }
        guard (AX.read(e.element,kAXEnabledAttribute) as? Bool) != false else { return .cannotPress }
        return .matched(e.element)
    }
    static func press(_ element: AXUIElement) -> AXError {
        let actions = AX.actions(element)
        guard let action = [kAXPressAction,kAXShowMenuAction].first(where:{actions.contains($0)}) else {
            return .actionUnsupported
        }
        // Un solo invio. Un timeout può verificarsi anche a comando già eseguito.
        AXUIElementSetMessagingTimeout(element,0.65)
        return AXUIElementPerformAction(element,action as CFString)
    }
}

// Il contenuto dei menu resta in memoria solo durante la consultazione.
// Caricare i sottomenu quando si aprono evita la lettura di interi alberi.
final class AccessibleMenu: NSObject, NSMenuDelegate {
    private let source: AXUIElement
    private let level: Int
    private let choose: (AXUIElement,String) -> Void
    private var commands: [(AXUIElement,String)] = []
    private var nested: [AccessibleMenu] = []
    init(_ source: AXUIElement, level: Int = 0, choose: @escaping (AXUIElement,String) -> Void) {
        self.source = source
        self.level = level
        self.choose = choose
    }
    func make() -> NSMenu? {
        let menu = NSMenu()
        menu.autoenablesItems = false
        fill(menu)
        return menu.items.isEmpty ? nil : menu
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        fill(menu)
        if menu.items.isEmpty {
            menu.addItem(withTitle:"Nessun comando disponibile",action:nil,keyEquivalent:"").isEnabled = false
        }
    }
    private func fill(_ menu: NSMenu) {
        menu.removeAllItems()
        commands.removeAll()
        nested.removeAll()
        let deadline = ProcessInfo.processInfo.systemUptime + 0.6
        let children = AX.childList(source,limit:201)
        var clipped = false
        for (index, child) in children.enumerated() {
            if index >= 200 || ProcessInfo.processInfo.systemUptime > deadline { clipped = true; break }
            guard (AX.read(child,kAXRoleAttribute) as? String) == kAXMenuItemRole else { continue }
            let title = AX.read(child,kAXTitleAttribute) as? String ?? ""
            let enabled = AX.read(child,kAXEnabledAttribute) as? Bool ?? false
            if title.isEmpty {
                if menu.items.last?.isSeparatorItem == false { menu.addItem(.separator()) }
                continue
            }
            let row = NSMenuItem(title:title,action:nil,keyEquivalent:"")
            if let mark = AX.read(child,kAXMenuItemMarkCharAttribute) as? String, !mark.isEmpty {
                row.state = mark == "-" ? .mixed : .on
            }
            if let next = AX.menu(child) {
                if level < 9 {
                    let sub = AccessibleMenu(next,level:level + 1,choose:choose)
                    nested.append(sub)
                    let m = NSMenu()
                    m.autoenablesItems = false
                    m.addItem(withTitle:"Caricamento…",action:nil,keyEquivalent:"")
                    m.delegate = sub
                    row.submenu = m
                    row.isEnabled = enabled
                } else { row.isEnabled = false }
            } else if enabled && AX.actions(child).contains(kAXPressAction) {
                row.tag = commands.count
                commands.append((child,title))
                row.target = self
                row.action = #selector(selectItem(_:))
                row.isEnabled = true
            } else { row.isEnabled = false }
            menu.addItem(row)
        }
        if menu.items.last?.isSeparatorItem == true { menu.removeItem(at:menu.items.count-1) }
        if clipped {
            menu.addItem(withTitle:"Altre voci nel menu originale…",action:nil,keyEquivalent:"").isEnabled = false
        }
    }
    @objc private func selectItem(_ sender: NSMenuItem) {
        guard commands.indices.contains(sender.tag) else { return }
        let (element,title) = commands[sender.tag]
        choose(element,title)
    }
    static func confirmed(_ element: AXUIElement, title: String, pid: pid_t) -> Bool {
        var current: pid_t = -1
        return AXUIElementGetPid(element,&current) == .success && current == pid
            && (AX.read(element,kAXEnabledAttribute) as? Bool) == true
            && (AX.read(element,kAXRoleAttribute) as? String) == kAXMenuItemRole
            && (AX.read(element,kAXTitleAttribute) as? String) == title
    }
}

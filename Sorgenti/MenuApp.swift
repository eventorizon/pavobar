import AppKit

enum Entry: Hashable { case access, mirror, window, native, point, center, refresh }

func routing(trusted: Bool, matched: Bool, visible: Bool, hasMenu: Bool, canLaunch: Bool, control: Bool) -> [Entry] {
    var rows=[Entry]()
    if !trusted { rows.append(.access) }
    if trusted && matched && hasMenu { rows.append(.mirror) }
    if canLaunch { rows.append(.window) }
    if control { rows.append(.center) }
    // Un comando nativo non deve finire sotto la fotocamera o dietro il divisore.
    if trusted && matched && visible { rows.append(.native) }
    if visible { rows.append(.point) }
    rows.append(.refresh)
    return rows
}

extension NSMenu {
    func heading(_ text:String) {
        let r=addItem(withTitle:text,action:nil,keyEquivalent:"")
        r.isEnabled=false
    }
    func gap() {
        if let previous=items.last,!previous.isSeparatorItem { addItem(.separator()) }
    }
    @discardableResult func operation(_ text:String, sign:String?=nil, key:String="", _ body:@escaping () -> Void) -> NSMenuItem {
        let receiver=Shortcut(body)
        let r=addItem(withTitle:text,action:#selector(Shortcut.run),keyEquivalent:key)
        r.target=receiver
        r.representedObject=receiver
        if let sign { r.image=smallSymbol(sign) }
        return r
    }
}
func smallSymbol(_ name:String) -> NSImage? {
    guard let s=NSImage(systemSymbolName:name,accessibilityDescription:nil) else { return nil }
    return s.withSymbolConfiguration(.init(pointSize:13,weight:.regular))
}

enum Intent {
    case consent
    case open(StatusItem)
    case original(StatusItem)
    case indicate(StatusItem)
    case settings
    case control(StatusItem)
    case execute(StatusItem, AXUIElement, String)
    case update
    case grid
    case toggle
    case startup
    case quit
    case help
    case leaveDivider
    case position(StatusItem,Bool)
}

// L'oggetto vive soltanto per la durata del menu, senza elenco memorizzato su disco.
final class Choices: NSObject, NSMenuDelegate {
    let item:StatusItem
    private let send:(Intent)->Void
    private var replica:AccessibleMenu?
    private(set) var mirrored=0
    private(set) var matched=false
    private(set) var hasWindow=false
    var dividerID:CGWindowID?
    init(_ item:StatusItem, send:@escaping (Intent)->Void) {
        self.item=item
        self.send=send
    }
    func provide(_ menu:NSMenu) {
        menu.autoenablesItems=false
        menu.removeAllItems()
        replica=nil;mirrored=0;matched=false;hasWindow=false
        let live=Target.locateAgain(item)
        guard let live else {
            menu.heading("L’icona è cambiata")
            menu.operation("Rileggi le icone",sign:"arrow.clockwise") { [send] in send(.update) }
            return
        }
        let visible=locate([live],strips:NSScreen.screens.map(Strip.forScreen)).first?.inBar == true
        let trusted=AXIsProcessTrusted()
        if !item.system,let d=Position.divider(dividerID),let inBar=Position.side(live.frame,d.frame) {
            let pin = !inBar
            if trusted {
                menu.operation(Position.command(pin),sign:pin ? "pin" : "pin.slash") { [send,item] in send(.position(item,pin)) }
            } else {
                menu.operation("Abilita Accessibilità per spostare…",sign:"pin") { [send] in send(.consent) }
            }
            menu.gap()
        }
        let status=Target.resolve(item)
        var copied=[NSMenuItem]()
        if case .matched(let e)=status {
            matched=true
            if let source=AX.menu(e) {
                let reader=AccessibleMenu(source) { [send,item] command,title in
                    send(.execute(item,command,title))
                }
                if let original=reader.make() {
                    replica=reader
                    copied=original.items
                    original.removeAllItems()
                    mirrored=copied.filter { !$0.isSeparatorItem }.count
                }
            }
        }
        let owner=item.process
        let isCC=owner?.bundleIdentifier=="com.apple.controlcenter"
        let tail=item.isTailscale
        hasWindow = !item.system && (tail || owner?.activationPolicy != .prohibited || owner?.bundleIdentifier=="at.obdev.littlesnitch.agent") && owner?.bundleURL?.pathExtension=="app"
        let route=routing(trusted:trusted,matched:matched,visible:visible,hasMenu:mirrored>0,canLaunch:hasWindow,control:isCC)
        let usable=copied.contains(where:{$0.isEnabled && !$0.isSeparatorItem})
        if !usable && trusted && !visible {
            if tail { menu.heading("Menu non esposto · usa la finestra") }
            else if !isCC && !hasWindow { menu.heading("Comandi non esposti dall’app") }
        }
        for kind in route {
            switch kind {
            case .access:
                menu.operation("Abilita i menu…",sign:"accessibility") { [send] in send(.consent) }
            case .mirror:
                menu.gap()
                for r in copied {menu.addItem(r)}
                menu.gap()
            case .window:
                let name=owner?.bundleIdentifier=="at.obdev.littlesnitch.agent" ? "Little Snitch" : item.appName
                menu.operation(tail ? "Apri la finestra di Tailscale" : "Apri "+name,sign:"macwindow") { [item,send] in send(.open(item)) }
            case .center:
                if item.extra?.identifier != "com.apple.menuextra.controlcenter" && trusted {
                    menu.operation("Apri Centro di Controllo",sign:"switch.2") { [item,send] in send(.control(item)) }
                }
                menu.operation("Impostazioni del Centro di Controllo…",sign:"gearshape") { [send] in send(.settings) }
            case .native:
                menu.operation("Pannello originale nella barra",sign:"menubar.rectangle") { [item,send] in send(.original(item)) }
            case .point:
                menu.operation("Indica nella barra",sign:"arrow.up.circle") { [item,send] in send(.indicate(item)) }
            case .refresh:
                if !usable && !visible && !hasWindow && !isCC {
                    menu.operation("Mostra il separatore…",sign:"line.3.horizontal.decrease") { [send] in send(.leaveDivider) }
                }
                if !usable {
                    menu.gap()
                    menu.operation("Rileggi le icone",sign:"arrow.clockwise") { [send] in send(.update) }
                }
            }
        }
    }
    func menuNeedsUpdate(_ menu:NSMenu) { provide(menu) }
}

extension StatusItem {
    var isTailscale:Bool {
        ["io.tailscale.ipn.macsys","io.tailscale.ipn.macos"].contains(process?.bundleIdentifier ?? "")
    }
    var menuIcon:NSImage? {
        let image=graphic(18)
        if symbol==nil { image?.size=NSSize(width:18,height:18) }
        return image
    }
}

enum Startup {
    case enabled, disabled, approval, manual
    var title:String {
        switch self {
        case .enabled,.disabled:return "Apri al login"
        case .approval:return "Autorizza l’avvio al login…"
        case .manual:return "Apri al login…"
        }
    }
}

final class MenuContents {
    #if PAVOBAR_SPARKLE
    var updates:Updates?
    #endif
    var dividerID:CGWindowID?
    let send:(Intent)->Void
    init(_ send:@escaping (Intent)->Void) { self.send=send }
    func populate(_ menu:NSMenu, items:[StatusItem], folded:Bool, problem:String?, trusted:Bool, startup:Startup?=nil) {
        menu.removeAllItems()
        menu.autoenablesItems=false
        let covered=items.filter(\.outside).sorted {
            let comparison=$0.name.localizedStandardCompare($1.name)
            return comparison == .orderedSame ? $0.key < $1.key : comparison == .orderedAscending
        }
        let exposed=items.filter{!$0.outside}
        if let issue=problem { menu.heading(issue);menu.gap() }
        if !trusted { menu.operation("Abilita i menu…",sign:"accessibility") { [send] in send(.consent) };menu.gap() }
        if !covered.isEmpty {
            menu.heading("Icone raccolte · "+String(covered.count))
            add(items:covered,to:menu)
        }
        if !exposed.isEmpty {
            menu.gap()
            if !covered.isEmpty {
                let row=menu.addItem(withTitle:"Visibili nella barra",action:nil,keyEquivalent:"")
                row.image=smallSymbol("menubar.rectangle")
                let sub=NSMenu(title:"Visibili nella barra")
                sub.autoenablesItems=false
                add(items:exposed,to:sub)
                row.submenu=sub
            } else {
                menu.heading("Nella barra")
                add(items:exposed,to:menu)
            }
        }
        if items.isEmpty { menu.heading("Nessuna icona rilevata") }
        menu.gap()
        menu.operation("Cerca nelle icone…",sign:"magnifyingglass",key:"f") { [send] in send(.grid) }
        let fold=menu.operation("Barra compatta") { [send] in send(.toggle) }
        fold.state=folded ? .on : .off
        if let status=startup {
            let item=menu.operation(status.title) { [send] in send(.startup) }
            item.state = status == .enabled ? .on : status == .approval ? .mixed : .off
        }
        #if PAVOBAR_SPARKLE
        updates?.add(to:menu)
        #endif
        menu.operation("Come organizzare la barra…",sign:"questionmark.circle") { [send] in send(.help) }
        menu.gap()
        menu.operation("Esci da PavoBar",sign:"power",key:"q") { [send] in send(.quit) }
    }
    private func add(items:[StatusItem],to menu:NSMenu) {
        for item in items {
            let row=menu.addItem(withTitle:item.name,action:nil,keyEquivalent:"")
            row.image=item.menuIcon
            row.toolTip=item.name+" · "+item.subtitle
            let commands=Choices(item,send:send)
            commands.dividerID=dividerID
            let sub=NSMenu(title:item.name)
            sub.autoenablesItems=false
            sub.heading("Lettura del menu…")
            sub.delegate=commands
            row.representedObject=commands
            row.submenu=sub
        }
    }
}

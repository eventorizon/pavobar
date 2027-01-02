import AppKit

final class Panel: NSObject, NSSearchFieldDelegate {
    let win = PaletteWindow(contentRect:.init(x:0,y:0,width:500,height:300),styleMask:.borderless,backing:.buffered,defer:false)
    let main = Backdrop()
    let doc = Flipped()
    let scroll = NSScrollView()
    let title = label("PavoBar",18,.semibold)
    let summary = label("",12,.medium)
    let badge = AppBadge()
    let search = NSSearchField()
    let hint = label("",11.5,.regular)
    let info = NSButton(title:"",target:nil,action:nil)
    let placeholder = label("Nessuna icona trovata",14,.medium)
    lazy var exit = symbolButton("xmark.circle.fill","Chiudi (Esc)",self,#selector(close))
    lazy var reload = symbolButton("arrow.clockwise","Aggiorna (⌘R)",self,#selector(refresh))
    var items = [StatusItem]()
    var tiles = [Tile]()
    var layout: ShelfLayout!
    var trusted = false
    var status = ""
    var selected: Int? = nil
    var eventTap: Any?
    var stateID = 0
    var shownMenu = false
    var awaitingAction = false
    var ending = false
    var marker: Marker?
    var isPreview = false
    var dividerID:CGWindowID?
    var onIntent:((Intent)->Void)?
    var onDismiss:(()->Void)?

    override init() {
        super.init()
        win.title = "PavoBar"
        win.setAccessibilityLabel("PavoBar, icone di stato")
        win.isReleasedWhenClosed=false
        win.backgroundColor = .clear
        win.isOpaque=false
        win.hasShadow=true
        win.isMovableByWindowBackground=true
        win.level = .floating
        win.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        win.animationBehavior = .none
        win.contentView=main
        main.autoresizingMask=[.width,.height]
        summary.textColor = .secondaryLabelColor
        hint.textColor = .secondaryLabelColor
        placeholder.alignment = .center
        placeholder.textColor = .secondaryLabelColor
        info.target = self
        info.action = #selector(moreInfo)
        info.isBordered = false
        info.bezelStyle = .inline
        info.font = .systemFont(ofSize:12,weight:.medium)
        info.contentTintColor = sky
        badge.image=NSApp.applicationIconImage
        badge.toolTip="PavoBar resta nella barra anche chiudendo la ricerca"
        badge.setAccessibilityLabel("PavoBar, trascina nel Dock")
        badge.imageScaling = .scaleProportionallyUpOrDown
        search.placeholderString="Cerca un’icona"
        search.delegate=self
        search.sendsSearchStringImmediately=true
        search.setAccessibilityLabel("Cerca fra le icone")
        search.font = .systemFont(ofSize:14)
        search.focusRingType = .none
        scroll.drawsBackground=false
        scroll.hasVerticalScroller=true
        scroll.scrollerStyle = .overlay
        scroll.autohidesScrollers=true
        scroll.documentView=doc
        for view: NSView in [badge,title,summary,exit,reload,search,scroll,hint,info] { main.addSubview(view) }
    }
    func installKeys() {
        eventTap = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [weak self] e in
            guard let s=self,s.win.isKeyWindow,!s.shownMenu else { return e }
            if e.modifierFlags.contains(.command) {
                switch e.charactersIgnoringModifiers?.lowercased() {
                case "r":s.refresh();return nil
                case "f":s.search.selectText(nil);return nil
                case "w":s.close();return nil
                case "q":if let command=s.onIntent { command(.quit) } else { s.close() };return nil
                case "c","v","x","a":
                    guard let text=s.search.currentEditor() as? NSTextView else {return e}
                    switch e.charactersIgnoringModifiers?.lowercased() {
                    case "c":text.copy(nil)
                    case "v":text.paste(nil)
                    case "x":text.cut(nil)
                    default:text.selectAll(nil)
                    }
                    return nil
                default:return e
                }
            }
            if e.modifierFlags.contains(.option) || e.modifierFlags.contains(.control) { return e }
            if let editor=s.search.currentEditor() as? NSTextView,editor.hasMarkedText() { return e }
            switch e.keyCode {
            case 53:s.close()
            case 125:s.step(s.layout.columns)
            case 126:s.step(-s.layout.columns)
            case 123,124:
                guard s.selected != nil else { return e }
                s.step(e.keyCode == 123 ? -1 : 1)
            case 36,76:
                if let i=s.selected,s.tiles.indices.contains(i) { s.chooseTile(s.tiles[i]) }
                else if s.tiles.count == 1 { s.chooseTile(s.tiles[0]) }
                else { s.step(1) }
            default:return e
            }
            return nil
        }
    }
    func step(_ delta: Int) {
        guard !tiles.isEmpty else { return }
        status="";hint.textColor = .secondaryLabelColor
        let idx = selected.map { max(0,min(tiles.count-1,$0+delta)) } ?? (delta<0 ? tiles.count-1 : 0)
        if let n=selected, tiles.indices.contains(n) { tiles[n].chosen=false }
        selected=idx
        tiles[idx].chosen=true
        doc.scrollToVisible(tiles[idx].frame)
        hover(tiles[idx].item,on:true)
    }
    @objc func close() {
        guard !ending else { return }
        ending=true
        marker?.orderOut(nil)
        win.orderOut(nil)
        stateID += 1
        if let tap=eventTap { NSEvent.removeMonitor(tap); eventTap=nil }
        if let dismiss=onDismiss { dismiss() } else { NSApp.terminate(nil) }
    }
    func prepare(frame: CGRect, count: Int) {
        layout=ShelfLayout(visibleFrame:frame,count:count)
        win.setFrame(layout.panel,display:false)
        let h=layout.panel.height,w=layout.panel.width
        let tiny=w<380
        badge.frame=NSRect(x:14,y:10,width:36,height:36)
        title.frame=NSRect(x:54,y:16,width:103,height:25)
        summary.frame=NSRect(x:160,y:20,width:max(0,w-245),height:18)
        summary.isHidden=tiny
        reload.frame=NSRect(x:w-78,y:12,width:30,height:30)
        exit.frame=NSRect(x:w-45,y:12,width:30,height:30)
        search.frame=NSRect(x:19,y:55,width:w-38,height:26)
        scroll.frame=NSRect(x:16,y:91,width:w-24,height:h-140)
        hint.frame=NSRect(x:20,y:h-29,width:max(0,w-175),height:19)
        info.frame=NSRect(x:w-152,y:h-33,width:137,height:26)
        if tiny { hint.frame.size.width=0 }
        win.invalidateShadow()
    }
    @objc func refresh() {
        guard !ending else { return }
        stateID += 1
        let gen=stateID
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else { return }
        let strips = NSScreen.screens.map(Strip.forScreen)
        let area = screen.visibleFrame
        trusted=AXIsProcessTrusted()
        let access=trusted
        let raw=Inventory.list(strips,trusted:false)
        prepare(frame:area,count:raw.count)
        items=raw
        status=""
        rebuild()
        guard access else { return }
        summary.stringValue="Verifica dei menu…"
        DispatchQueue.global(qos:.userInitiated).async { [weak self] in
            let loaded=Inventory.list(strips,trusted:true)
            DispatchQueue.main.async {
                guard let s=self, s.stateID==gen,!s.shownMenu,!s.awaitingAction else { return }
                let previous=s.selected.flatMap { s.tiles.indices.contains($0) ? s.tiles[$0].item.key : nil }
                let offset=s.scroll.contentView.bounds.origin
                s.items=loaded
                if loaded.count != raw.count { s.prepare(frame:area,count:loaded.count) }
                s.rebuild()
                s.scroll.contentView.scroll(to:offset)
                if let key=previous, let n=s.tiles.firstIndex(where:{$0.item.key==key}) {
                    s.selected=n
                    s.tiles[n].chosen=true
                }
            }
        }
    }
    func controlTextDidChange(_ obj: Notification) { status="";rebuild() }
    func standardHint() -> String {
        if !status.isEmpty { return status }
        if tiles.isEmpty { return items.isEmpty ? "⌘R per aggiornare" : "Prova un altro nome" }
        return trusted ? "Clic per i comandi  ·  Esc per chiudere" : "I menu richiedono Accessibilità"
    }
    func hover(_ item: StatusItem, on: Bool) {
        if !status.isEmpty { return }
        hint.stringValue = on ? item.name+"  ·  "+item.subtitle : standardHint()
    }
    func note(_ text: String) {
        status=text;hint.stringValue=text;hint.toolTip=text
        hint.textColor = sky
    }
    func rebuild() {
        selected=nil
        hint.textColor = .secondaryLabelColor
        hint.toolTip=nil
        doc.subviews.forEach { $0.removeFromSuperview() }
        tiles.removeAll()
        let query=search.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
        let list=items.filter { $0.matches(query) }
        let off=list.filter(\.outside).count
        summary.stringValue="\(list.count) " + (list.count==1 ? "icona" : "icone") + "   ·   \(off) fuori barra"
        if off>0 {
            let text=NSMutableAttributedString(string:"●  "+summary.stringValue)
            text.addAttribute(.foregroundColor,value:sky,range:NSRange(location:0,length:1))
            summary.attributedStringValue=text
        }
        let cols=layout.columns
        doc.frame=NSRect(x:0,y:0,width:scroll.contentSize.width,height:max(scroll.contentSize.height,CGFloat((list.count+cols-1)/cols)*80))
        for (i,item) in list.enumerated() {
            let b=Tile(item,detail:{ [weak self] on in self?.hover(item,on:on) },
                       more:{ [weak self] e in self?.options(item,event:e) })
            b.frame.origin=NSPoint(x:CGFloat(i%cols)*92,y:CGFloat(i/cols)*80)
            b.target=self
            b.action=#selector(chooseTile(_:))
            tiles.append(b)
            doc.addSubview(b)
        }
        if list.isEmpty {
            placeholder.frame=CGRect(x:0,y:doc.bounds.midY-10,width:doc.bounds.width,height:20)
            doc.addSubview(placeholder)
        }
        scroll.contentView.scroll(to:.zero)
        scroll.reflectScrolledClipView(scroll.contentView)
        hint.stringValue=standardHint()
        info.title=trusted ? "Come funziona" : "Abilita i menu…"
        info.setAccessibilityLabel(info.title)
    }
}

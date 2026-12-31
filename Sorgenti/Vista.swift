import AppKit

let blue = NSColor(srgbRed:0.24,green:0.40,blue:0.94,alpha:1)
let sky = NSColor(name:nil) { a in
    a.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua ? .init(srgbRed:0.48,green:0.73,blue:1,alpha:1) : blue
}

class Flipped: NSView { override var isFlipped: Bool { true } }

final class PaletteWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class Backdrop: Flipped {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect:bounds.insetBy(dx:0.5,dy:0.5),xRadius:21,yRadius:21)
        let dark = effectiveAppearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua
        let paper = dark ? NSColor(srgbRed:0.135,green:0.142,blue:0.175,alpha:1) : NSColor(srgbRed:0.98,green:0.984,blue:1,alpha:1)
        let top = dark ? NSColor(srgbRed:0.161,green:0.184,blue:0.238,alpha:1) : NSColor(srgbRed:0.927,green:0.947,blue:1,alpha:1)
        paper.setFill(); path.fill()
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        NSGradient(starting:top,ending:paper)?.draw(from:.zero,to:CGPoint(x:0,y:132),options:[])
        NSColor.separatorColor.withAlphaComponent(dark ? 0.3 : 0.13).setFill()
        CGRect(x:18,y:bounds.height-39,width:bounds.width-36,height:1).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSColor.labelColor.withAlphaComponent(0.13).setStroke();path.stroke()
    }
}
func label(_ str: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSTextField {
    let v = NSTextField(labelWithString:str)
    v.font = NSFont.systemFont(ofSize:size,weight:weight)
    v.lineBreakMode = .byTruncatingTail
    v.maximumNumberOfLines = 1
    v.textColor = .labelColor
    return v
}
func symbolButton(_ name: String, _ tip: String, _ target: AnyObject, _ action: Selector) -> NSButton {
    let b = NSButton(image:NSImage(systemSymbolName:name,accessibilityDescription:tip) ?? NSImage(),target:target,action:action)
    b.isBordered = false
    b.bezelStyle = .regularSquare
    b.imageScaling = .scaleNone
    b.symbolConfiguration = .init(pointSize:15,weight:.medium)
    b.contentTintColor = .secondaryLabelColor
    b.toolTip = tip
    b.setAccessibilityLabel(tip)
    return b
}

final class Tile: NSButton {
    override var isFlipped: Bool { true }
    let item: StatusItem
    private let picture: NSImageView
    private let caption: NSTextField
    private let detail: (Bool) -> Void
    private let more: (NSEvent) -> Void
    private var hovered = false
    var chosen = false { didSet { needsDisplay = true } }
    private var area: NSTrackingArea?
    init(_ item: StatusItem, detail: @escaping (Bool) -> Void, more: @escaping (NSEvent) -> Void) {
        self.item = item
        self.detail = detail
        self.more = more
        picture = NSImageView()
        caption = label(item.name,11,.medium)
        super.init(frame:NSRect(x:0,y:0,width:92,height:80))
        setButtonType(.momentaryChange)
        title = ""
        isBordered = false
        focusRingType = .none
        toolTip = item.name + " · " + item.subtitle + "\nClic per i comandi"
        setAccessibilityLabel(item.name + ", " + item.subtitle)
        let system = item.symbol != nil
        picture.image = item.graphic(system ? 33 : 39)
        picture.imageScaling = .scaleProportionallyUpOrDown
        picture.frame = system ? NSRect(x:34,y:14,width:24,height:24) : NSRect(x:26,y:6,width:40,height:40)
        picture.contentTintColor = system ? sky : nil
        picture.setAccessibilityElement(false)
        addSubview(picture)
        caption.frame = NSRect(x:2,y:48,width:88,height:29)
        caption.alignment = .center
        caption.cell?.usesSingleLineMode = false
        caption.cell?.wraps = true
        caption.maximumNumberOfLines = 2
        caption.lineBreakMode = .byWordWrapping
        if let f=caption.font, (item.name as NSString).size(withAttributes:[.font:f]).width > 87,
           !item.name.contains(" ") {
            caption.lineBreakMode = .byTruncatingMiddle
            caption.maximumNumberOfLines = 1
        }
        caption.setAccessibilityElement(false)
        addSubview(caption)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ point: NSPoint) -> NSView? {
        return super.hitTest(point) == nil ? nil : self
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let a=area { removeTrackingArea(a) }
        let a=NSTrackingArea(rect:.zero,options:[.activeInKeyWindow,.mouseEnteredAndExited,.inVisibleRect],owner:self,userInfo:nil)
        area=a
        addTrackingArea(a)
    }
    override func mouseEntered(with event: NSEvent) { hovered=true;needsDisplay=true;detail(true) }
    override func mouseExited(with event: NSEvent) { hovered=false;needsDisplay=true;detail(false) }
    override func rightMouseDown(with event: NSEvent) { more(event) }
    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) { more(event) } else { super.mouseDown(with:event) }
    }
    override func draw(_ dirtyRect: NSRect) {
        if hovered || chosen || isHighlighted {
            sky.withAlphaComponent(isHighlighted ? 0.22 : 0.115).setFill()
            let path=NSBezierPath(roundedRect:bounds.insetBy(dx:2,dy:2),xRadius:12,yRadius:12)
            path.fill()
            if chosen { sky.withAlphaComponent(0.72).setStroke();path.lineWidth=1.5;path.stroke() }
        }
        if item.symbol != nil {
            sky.withAlphaComponent(0.105).setFill()
            NSBezierPath(roundedRect:NSRect(x:29,y:9,width:34,height:34),xRadius:9,yRadius:9).fill()
        }
        if item.outside {
            sky.setFill()
            NSBezierPath(ovalIn:NSRect(x:69,y:11,width:7,height:7)).fill()
        }
    }
}

final class Shortcut: NSObject {
    private let operation: () -> Void
    init(_ op: @escaping () -> Void) { operation=op }
    @objc func run() { operation() }
}

final class Marker: NSWindow {
    init(at box: CGRect) {
        let origin = NSScreen.screens.first?.frame.maxY ?? 0
        let r = NSRect(x:box.midX-18,y:origin-box.maxY-37,width:36,height:36)
        super.init(contentRect:r,styleMask:.borderless,backing:.buffered,defer:false)
        isReleasedWhenClosed=false
        ignoresMouseEvents=true
        backgroundColor = .clear
        isOpaque=false
        level = .popUpMenu
        let arrow = NSImageView(frame:NSRect(origin:.zero,size:r.size))
        arrow.image = NSImage(systemSymbolName:"arrow.up.circle.fill",accessibilityDescription:"Icona originale")
        arrow.symbolConfiguration = .init(pointSize:27,weight:.bold)
        arrow.contentTintColor = blue
        contentView = arrow
    }
}

// Il Dock riceve l'URL dell'app solo per trascinamento esplicito.
// Niente scritture nelle preferenze del Dock e nessun riavvio di processi.
final class AppBadge: NSImageView, NSDraggingSource {
    var startingPoint: NSPoint?
    var dragging=false
    override var mouseDownCanMoveWindow: Bool { false }
    override func mouseDown(with event:NSEvent) { startingPoint=event.locationInWindow }
    override func mouseUp(with event:NSEvent) { startingPoint=nil }
    override func mouseDragged(with event:NSEvent) {
        guard let start=startingPoint, !dragging, let artwork=image,
              Bundle.main.bundleURL.pathExtension=="app" else { return }
        let here=event.locationInWindow
        guard hypot(start.x-here.x,start.y-here.y)>3 else { return }
        let d=NSDraggingItem(pasteboardWriter:Bundle.main.bundleURL as NSURL)
        d.setDraggingFrame(bounds,contents:artwork)
        dragging=true
        beginDraggingSession(with:[d],event:event,source:self)
    }
    func draggingSession(_ session:NSDraggingSession,sourceOperationMaskFor context:NSDraggingContext) -> NSDragOperation {
        return context == .outsideApplication ? [.copy,.link,.generic] : []
    }
    func draggingSession(_ session:NSDraggingSession,endedAt screenPoint:NSPoint,operation:NSDragOperation) {
        startingPoint=nil;dragging=false
        if !NSApp.isActive { window?.orderOut(nil) }
    }
}

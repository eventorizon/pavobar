import AppKit

// Le coordinate AppKit hanno l'origine a sinistra in basso. Si possono usare solo i punti
// a destra della fotocamera e appartenenti al display in cui si trova il comando.
struct TopZone {
    let frame: CGRect
    let safeWidth: CGFloat
    init(_ frame: CGRect, _ right: CGFloat? = nil) {
        self.frame=frame
        self.safeWidth=min(frame.width, right.flatMap { $0>0 ? $0 : nil } ?? frame.width)
    }
    static func screens() -> [TopZone] {
        NSScreen.screens.map { TopZone($0.frame,$0.auxiliaryTopRightArea?.width) }
    }
    func holds(_ f: CGRect) -> Bool {
        f.width>2 && f.height>0 && abs(f.maxY-frame.maxY)<8 &&
        f.minX >= frame.maxX-safeWidth-0.5 && f.maxX<=frame.maxX+2
    }
    static func canFold(button: CGRect, divider: CGRect, zones:[TopZone]) -> Bool {
        zones.contains { $0.holds(button) && $0.holds(divider) && divider.maxX <= button.minX + 1 }
    }
    static func length(_ zones: [TopZone]) -> CGFloat {
        let start = zones.map{$0.frame.minX}.min() ?? 0
        let end = zones.map{$0.frame.maxX}.max() ?? 2048
        return max(4096, end-start+512)
    }
}

// Si registrano le posizioni iniziali dei soli due elementi dell'app.
// Il confine si allarga solo quando abbiamo accertato che non coprirà il pulsante.
final class Fold {
    let button: NSStatusItem
    private(set) var divider:NSStatusItem?
    private(set) var folded=false
    private(set) var problem:String?
    var onChange:(() -> Void)?
    private let prefs:UserDefaults
    private let dividerName="VentaglioBoundary"
    private var ticket=0
    private var stopped=false
    private var critical=Set<CGWindowID>()
    private let bar=NSStatusBar.system
    private let btnName="VentaglioPrimary"
    var requested:Bool { prefs.bool(forKey:"FoldMenu") }
    init(defaults:UserDefaults = .standard) {
        prefs=defaults
        let edge=Self.systemEdge()
        critical=Set(edge.map(\.id))
        let right=CGDisplayBounds(CGMainDisplayID()).maxX
        let fallback:CGFloat = TopZone.screens().contains { $0.safeWidth < $0.frame.width } ? 286 : 195
        // Le preferenze di posizione sono distanze dal bordo destro. Alla prima
        // apertura seguiamo il gruppo reale, inclusa la larghezza della data.
        let position=edge.last.map{max(90,right - $0.frame.minX - 5)} ?? fallback
        var policy:[String:Any]=["NSStatusItem Preferred Position "+btnName:1.0,
                                "NSStatusItem Preferred Position "+dividerName:Double(position),
                                "FoldMenu":true]
        prefs.register(defaults:policy)
        if prefs !== UserDefaults.standard {
            policy.removeValue(forKey:"FoldMenu")
            UserDefaults.standard.register(defaults:policy)
        }
        button=bar.statusItem(withLength:24)
        button.autosaveName=btnName
        button.isVisible=true
        button.button?.image=Self.logo()
        button.button?.imagePosition = .imageOnly
        button.button?.setAccessibilityLabel("PavoBar")
        button.button?.toolTip="PavoBar · Menu delle app"
    }
    // Versione monocromatica a cinque piume con occhi in negativo.
    static func logo() -> NSImage {
        let image=NSImage(size:NSSize(width:20,height:18),flipped:false) { _ in
            NSColor.black.setFill()
            for i in -2...2 {
                NSGraphicsContext.saveGraphicsState()
                let a=NSAffineTransform()
                a.translateX(by:10,yBy:3.3)
                a.rotate(byDegrees:CGFloat(i)*35)
                a.concat()
                let radius:CGFloat=11.2-CGFloat(abs(i))*1.65
                let stem=NSBezierPath()
                stem.move(to:.init(x:0,y:1.75))
                stem.curve(to:.init(x:-1.95,y:radius),controlPoint1:.init(x:-0.65,y:4.7),controlPoint2:.init(x:-1.95,y:radius-2))
                stem.curve(to:.init(x:1.95,y:radius),controlPoint1:.init(x:-1.95,y:radius+3.1),controlPoint2:.init(x:1.95,y:radius+3.1))
                stem.curve(to:.init(x:0,y:1.75),controlPoint1:.init(x:1.95,y:radius-2),controlPoint2:.init(x:0.65,y:4.7))
                stem.close()
                stem.windingRule = .evenOdd
                stem.appendOval(in:CGRect(x:-0.9,y:radius-0.95,width:1.8,height:2.1))
                stem.fill()
                NSGraphicsContext.restoreGraphicsState()
            }
            NSBezierPath(ovalIn:CGRect(x:8.45,y:0.97,width:3.1,height:3.1)).fill()
            return true
        }
        image.isTemplate=true
        image.accessibilityDescription="PavoBar"
        return image
    }
    var dividerID:CGWindowID? {
        guard let n=divider?.button?.window?.windowNumber,n>0 else {return nil}
        return CGWindowID(exactly:n)
    }
    private(set) var busy=false
    func move(_ item:StatusItem,toBar:Bool,done:@escaping(String?)->Void) {
        guard !busy,!stopped,let id=dividerID,let line=divider,
              let front=NSWorkspace.shared.frontmostApplication?.processIdentifier else {return}
        guard AXIsProcessTrusted(),CGPreflightPostEventAccess() else {done("Abilita Accessibilità per PavoBar.");return}
        // Mostra il separatore senza toccare la preferenza di compattezza.
        busy=true
        ticket+=1
        let key=ticket
        line.length=12
        line.button?.title="│"
        folded=false
        DispatchQueue.main.asyncAfter(deadline:.now()+0.32) { [weak self] in
            guard let s=self,!s.stopped else {return}
            guard s.ticket==key else {s.busy=false;done("Schermo cambiato. Riprova.");return}
            let error=Position.drag(item,dividerID:id,toBar:toBar,front:front)
            DispatchQueue.main.asyncAfter(deadline:.now()+(error==nil ? 0.4 : 0)) {
                guard !s.stopped else {return}
                s.arrange()
                let check=s.ticket
                DispatchQueue.main.asyncAfter(deadline:.now()+1.05) {
                    s.busy=false
                    guard !s.stopped else {return}
                    if let error {done(error);return}
                    guard check==s.ticket,let icon=Target.locateAgain(item),let d=Position.divider(id),
                          Position.side(icon.frame,d.frame)==toBar,
                          (!toBar || Target.visible(item) != nil),
                          (!s.requested || (s.folded && (toBar || Target.visible(item)==nil))) else {
                        done("Posizione non confermata. Controlla la barra o usa ⌘ e trascina.");return
                    }
                    done(nil)
                }
            }
        }
    }
    func change(_ compact:Bool) {
        prefs.set(compact,forKey:"FoldMenu")
        arrange()
    }
    // Protegge il gruppo di sistema contiguo sul lato destro della barra.
    // L'elenco usa soltanto ID e posizioni delle finestre, senza immagini.
    private static func systemEdge() -> [StatusWindow] {
        let display=CGDisplayBounds(CGMainDisplayID())
        let windows=StatusWindow.read().filter {
            $0.pid != getpid() && $0.shown && abs($0.frame.minY-display.minY)<=6 &&
            $0.frame.height<=48 && $0.frame.minX>=display.minX && $0.frame.maxX<=display.maxX+3
        }.sorted{$0.x>$1.x}
        return Array(windows.prefix {
            NSRunningApplication(processIdentifier:$0.pid)?.bundleIdentifier=="com.apple.controlcenter"
        })
    }
    func arrange() {
        guard !stopped else { return }
        ticket += 1
        let generation=ticket
        problem=nil
        if let d=divider { d.length=12; d.button?.title="│" }
        folded=false
        if divider==nil {
            let line=bar.statusItem(withLength:12)
            line.autosaveName=dividerName
            line.button?.title="│"
            line.button?.toolTip="Con ⌘ trascina a destra le icone che vuoi tenere visibili"
            divider=line
        }
        guard requested else {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.3) { [weak self] in
                guard let s=self,s.ticket==generation,!s.stopped else {return}
                s.onChange?()
            }
            return
        }
        place(generation,remaining:3)
    }
    private func place(_ generation:Int,remaining:Int) {
        DispatchQueue.main.asyncAfter(deadline:.now()+0.18) { [weak self] in
            guard let s=self,s.ticket==generation,!s.stopped,let d=s.divider else {return}
            let zones=TopZone.screens()
            guard let bf=s.button.button?.window?.frame,let df=d.button?.window?.frame,
                  TopZone.canFold(button:bf,divider:df,zones:zones) else {
                if remaining>0 { s.place(generation,remaining:remaining-1) }
                else { s.fail("Porta la linea a sinistra di PavoBar con ⌘.") }
                return
            }
            d.button?.title=""
            d.length=TopZone.length(zones)
            s.folded=true
            DispatchQueue.main.asyncAfter(deadline:.now()+0.25) { [weak self] in
                guard let s=self,s.ticket==generation,!s.stopped else { return }
                let now=StatusWindow.read()
                let buttonVisible=now.contains { $0.pid==getpid() && $0.shown && $0.frame.width<100 && $0.frame.width>=15 }
                let edge=Set(locate(now,strips:NSScreen.screens.map(Strip.forScreen)).filter(\.inBar).map{ $0.win.id })
                let missing=s.critical.intersection(Set(now.map(\.id))).subtracting(edge)
                guard buttonVisible,let box=s.button.button?.window?.frame,TopZone.screens().contains(where:{$0.holds(box)}),missing.isEmpty
                else { s.fail("Spazio insufficiente per i controlli essenziali.");return }
                s.onChange?()
            }
        }
    }
    private func fail(_ message:String) {
        ticket += 1
        divider?.length=12
        divider?.button?.title="│"
        folded=false
        problem=message
        onChange?()
    }
    func stop() {
        guard !stopped else {return}
        stopped=true
        ticket+=1
        if let d=divider { d.length=12;bar.removeStatusItem(d) }
        divider=nil
        button.menu=nil
        bar.removeStatusItem(button)
        folded=false
    }
}

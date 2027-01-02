import AppKit

// Lato e stato provengono dalla barra reale, anche dopo un riordino manuale.
// Nessuna tabella per nomi di app (una stessa app può avere più elementi).
enum Position {
    static func side(_ icon:CGRect, _ line:CGRect) -> Bool? {
        guard abs(icon.minY-line.minY)<=3, icon.width>=6, line.width>=6 else {return nil}
        if icon.minX >= line.maxX-0.5 {return true}
        if icon.maxX <= line.minX+0.5 {return false}
        return nil
    }
    static func divider(_ id:CGWindowID?) -> StatusWindow? {
        guard let id else {return nil}
        return StatusWindow.read().first{$0.pid==getpid() && $0.id==id}
    }
    static func command(_ bar:Bool) -> String {
        bar ? "Mantieni nella barra" : "Raccogli nel pavone"
    }
    static func fits(_ icon:CGRect, _ line:CGRect, strip:Strip, menuEnd:CGFloat, toBar:Bool) -> Bool {
        let start=max(strip.right.minX,menuEnd+6)
        return side(icon,line) == !toBar && strip.passes(icon) && strip.passes(line)
            && line.width<=48 && min(icon.minX,line.minX)>=start
            && max(icon.maxX,line.maxX)<=strip.right.maxX
            && line.height>=12 && abs(icon.midY-line.midY)<4
    }
    // Legge la sola geometria. Se non è determinabile, nessun gesto.
    static func menuEnd(_ pid:pid_t, strip:Strip) -> CGFloat? {
        let app=AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app,0.18)
        guard let m=AX.read(app,kAXMenuBarAttribute), CFGetTypeID(m)==AXUIElementGetTypeID() else {return nil}
        return AX.childList(m as! AXUIElement,limit:64).compactMap(AX.rect)
            .filter{abs($0.minY-strip.display.minY)<=6 && $0.minX>=strip.display.minX && $0.maxX<=strip.display.maxX}
            .map(\.maxX).max()
    }

    // Rifiuta finestre sovrapposte, variazioni del bersaglio e interazioni in corso.
    static func exposed(_ w:StatusWindow, at p:CGPoint, rows:[[String:Any]]) -> Bool {
        for row in rows {
            guard let bounds=row[kCGWindowBounds as String] as? [String:Any],
                  let box=CGRect(dictionaryRepresentation:bounds as CFDictionary),box.contains(p),
                  (row[kCGWindowAlpha as String] as? CGFloat ?? 1)>0 else {continue}
            return row[kCGWindowNumber as String] as? CGWindowID == w.id
                && row[kCGWindowOwnerPID as String] as? pid_t == w.pid && box==w.frame
        }
        return false
    }
    static func drag(_ item:StatusItem, dividerID:CGWindowID, toBar:Bool, front:pid_t) -> String? {
        let changed="Barra cambiata. Riprova dal pavone."
        let unavailable="Icona non raggiungibile. Prova con un menu più corto o usa ⌘ e trascina."
        guard AXIsProcessTrusted(), CGPreflightPostEventAccess() else {return "Abilita Accessibilità per PavoBar."}
        guard !item.system,item.window.pid != getpid(),case .matched=Target.resolve(item),
              let w=Target.visible(item),let d=divider(dividerID),d.shown else {return unavailable}
        let screens=NSScreen.screens.map(Strip.forScreen)
        guard let strip=screens.first(where:{$0.display.contains(d.frame)}),
              let edge=menuEnd(front,strip:strip),
              fits(w.frame,d.frame,strip:strip,menuEnd:edge,toBar:toBar) else {return unavailable}
        let start=CGPoint(x:w.x,y:w.frame.midY)
        let end=CGPoint(x:toBar ? d.frame.maxX-1 : d.frame.minX+1,y:d.frame.midY)
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier==front,
              let rows=CGWindowListCopyWindowInfo(.optionOnScreenOnly,kCGNullWindowID) as? [[String:Any]],
              exposed(w,at:start,rows:rows),exposed(d,at:end,rows:rows),
              NSEvent.pressedMouseButtons==0,
              CGEventSource.flagsState(.hidSystemState).intersection([.maskCommand,.maskAlternate,.maskShift,.maskControl]).isEmpty,
              let origin=CGEvent(source:nil)?.location else {return changed}
        func event(_ kind:CGEventType,_ point:CGPoint)->CGEvent? {
            let e=CGEvent(mouseEventSource:nil,mouseType:kind,mouseCursorPosition:point,mouseButton:.left)
            e?.flags = kind == .leftMouseUp ? [] : .maskCommand
            return e
        }
        guard let down=event(.leftMouseDown,start),let move=event(.leftMouseDragged,end),
              let up=event(.leftMouseUp,end) else {return changed}
        // Un solo trascinamento orizzontale. Preparare il rilascio prima del down.
        down.post(tap:.cghidEventTap)
        usleep(90000)
        move.post(tap:.cghidEventTap)
        usleep(120000)
        up.post(tap:.cghidEventTap)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.055) {
            if let p=CGEvent(source:nil)?.location,abs(p.x-end.x)<2,abs(p.y-end.y)<2,
               NSEvent.pressedMouseButtons==0 { CGWarpMouseCursorPosition(origin) }
        }
        return nil
    }
}

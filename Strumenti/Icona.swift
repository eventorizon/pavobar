import AppKit

// Marchio disegnato con tracciati vettoriali alla risoluzione di destinazione.
func rgb(_ n: Int) -> NSColor {
    NSColor(srgbRed:CGFloat(n >> 16) / 255,green:CGFloat((n >> 8) & 255) / 255,blue:CGFloat(n & 255) / 255,alpha:1)
}
func draw(_ px: Int, url: URL) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:px,pixelsHigh:px,bitsPerSample:8,
        samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    let ctx=NSGraphicsContext(bitmapImageRep:bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current=ctx
    ctx.cgContext.scaleBy(x:CGFloat(px)/1024,y:CGFloat(px)/1024)
    let inset: CGFloat = px <= 32 ? 50 : 98
    let r = CGRect(x:inset,y:inset,width:1024-2*inset,height:1024-2*inset)
    let bg = NSBezierPath(roundedRect:r,xRadius:r.width*0.23,yRadius:r.width*0.23)
    let shade = NSShadow()
    shade.shadowOffset = .init(width:0,height:-14)
    shade.shadowBlurRadius = 21
    shade.shadowColor = NSColor.black.withAlphaComponent(0.35)
    NSGraphicsContext.saveGraphicsState()
    shade.set()
    rgb(0x121932).setFill();bg.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors:[rgb(0x273753),rgb(0x101833),rgb(0x090D25)])!.draw(in:bg,angle:-75)
    NSColor.white.withAlphaComponent(0.24).setStroke();bg.lineWidth=3;bg.stroke()
    // Coda del pavone. Sagoma e occhi vengono tracciati a ogni scala senza bitmap esterne.
    let small=px<=32
    let leaves=[(0x302297,0x966BFA),(0x1740AB,0x48B8FF),(0x05619A,0x1BDFDD),(0x047277,0x54F2BD)]
    let count=small ? 2 : 3
    for value in (0...count).reversed() {
        for side in value==0 ? [1] : [-1,1] {
            NSGraphicsContext.saveGraphicsState()
            let c=ctx.cgContext
            c.translateBy(x:512,y:small ? 293:315)
            let scale:CGFloat = (small ? 1.09:1) - CGFloat(value)*(small ? 0.125:0.081)
            c.rotate(by:CGFloat(value * side) * (small ? 33.5 : 23.8) * .pi / 180)
            c.scaleBy(x:scale*(small ? 1.35:1),y:scale)
            let leaf=NSBezierPath()
            leaf.move(to:.init(x:0,y:-16))
            leaf.curve(to:.init(x:-86,y:395),controlPoint1:.init(x:-29,y:95),controlPoint2:.init(x:-97,y:266))
            leaf.curve(to:.init(x:0,y:508),controlPoint1:.init(x:-81,y:473),controlPoint2:.init(x:-39,y:508))
            leaf.curve(to:.init(x:86,y:395),controlPoint1:.init(x:39,y:508),controlPoint2:.init(x:81,y:473))
            leaf.curve(to:.init(x:0,y:-16),controlPoint1:.init(x:97,y:266),controlPoint2:.init(x:29,y:95))
            leaf.close()
            let pair=leaves[3-value]
            c.setShadow(offset:CGSize(width:0,height:-8),blur:16,color:NSColor.black.withAlphaComponent(0.55).cgColor)
            rgb(pair.0).setFill();leaf.fill();c.setShadow(offset:.zero,blur:0,color:nil)
            NSGradient(starting:rgb(pair.0),ending:rgb(pair.1))!.draw(in:leaf,angle:83)
            NSColor.white.withAlphaComponent(0.25).setStroke();leaf.lineWidth=3;leaf.stroke()
            if !small {
                let vein=NSBezierPath()
                vein.move(to:.init(x:0,y:125))
                vein.line(to:.init(x:0,y:355))
                NSColor.white.withAlphaComponent(0.32).setStroke()
                vein.lineWidth=4;vein.stroke()
                let halo=NSBezierPath(ovalIn:CGRect(x:-57,y:334,width:114,height:132))
                NSGradient(starting:rgb(0xFFD188),ending:rgb(0xFFEEB4))!.draw(in:halo,angle:90)
            }
            let eye=NSBezierPath(ovalIn:CGRect(x:-40,y:352,width:80,height:97))
            NSGradient(starting:rgb(0x2555C8),ending:rgb(0x081840))!.draw(in:eye,angle:83)
            if !small {
                NSColor.white.withAlphaComponent(0.88).setFill()
                NSBezierPath(ovalIn:CGRect(x:-23,y:413,width:17,height:17)).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    let body=NSBezierPath()
    body.move(to:.init(x:485,y:246))
    body.curve(to:.init(x:456,y:376),controlPoint1:.init(x:409,y:286),controlPoint2:.init(x:427,y:340))
    body.curve(to:.init(x:486,y:470),controlPoint1:.init(x:482,y:407),controlPoint2:.init(x:487,y:420))
    body.curve(to:.init(x:583,y:488),controlPoint1:.init(x:485,y:538),controlPoint2:.init(x:567,y:543))
    body.curve(to:.init(x:546,y:434),controlPoint1:.init(x:582,y:453),controlPoint2:.init(x:551,y:452))
    body.curve(to:.init(x:586,y:312),controlPoint1:.init(x:531,y:397),controlPoint2:.init(x:591,y:368))
    body.curve(to:.init(x:485,y:246),controlPoint1:.init(x:582,y:253),controlPoint2:.init(x:529,y:227))
    body.close()
    let bill=NSBezierPath()
    bill.move(to:.init(x:563,y:499));bill.line(to:.init(x:626,y:466));bill.line(to:.init(x:557,y:462));bill.close()
    rgb(0xFFD284).setFill();bill.fill()
    NSGraphicsContext.saveGraphicsState()
    let shadow=NSShadow()
    shadow.shadowOffset=CGSize(width:0,height:-8)
    shadow.shadowBlurRadius=24
    shadow.shadowColor=NSColor.black.withAlphaComponent(0.5)
    shadow.set()
    NSColor.white.setFill();body.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting:rgb(0x93E9F9),ending:rgb(0xFFFFFF))!.draw(in:body,angle:80)
    if !small {
        rgb(0x11345C).setFill()
        NSBezierPath(ovalIn:CGRect(x:541,y:479,width:15,height:15)).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using:.png,properties:[:])!.write(to:url)
}
let root=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
for size in [16,32,128,256,512] {
    for s in 1...2 {
        let name="icon_\(size)x\(size)"+(s==2 ? "@2x" : "")+".png"
        try draw(size*s,url:root.appendingPathComponent(name))
    }
}

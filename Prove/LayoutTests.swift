import Foundation
func verifyShelfLayout() {
    let frames: [CGRect] = [
        CGRect(x: 0, y: 0, width: 320, height: 260),
        CGRect(x: 0, y: 0, width: 800, height: 600),
        CGRect(x: 0, y: 0, width: 1512, height: 910),
        CGRect(x: 0, y: 0, width: 2048, height: 1100),
        CGRect(x: -1440, y: -500, width: 1440, height: 850)
    ]
    
    for f in frames {
        precondition(f.width >= 320 && f.height >= 260)
        
        for count in 0...200 {
            let l = ShelfLayout(visibleFrame: f, count: count)
            
            precondition(l.panel.minX >= f.minX + 12)
            precondition(l.panel.maxX <= f.maxX - 12)
            precondition(l.panel.minY >= f.minY + 12)
            precondition(l.panel.maxY <= f.maxY - 12)
            
            precondition(l.columns >= 1 && l.columns <= 8)
            precondition(l.visibleRows >= 1 && l.visibleRows <= 5)
            
            if count == 0 {
                precondition(l.totalRows == 0)
            } else {
                let expected = (count + l.columns - 1) / l.columns
                precondition(l.totalRows == expected)
            }
            
            let expW = CGFloat(l.columns) * 92.0 + 32.0
            precondition(abs(l.panel.width - expW) < 0.01)
            
            let expH = CGFloat(l.visibleRows) * 80.0 + 140.0
            precondition(abs(l.panel.height - expH) < 0.01)
        }
    }
}

import Foundation
import CoreGraphics

struct ShelfLayout {
    let panel: CGRect
    let columns: Int
    let visibleRows: Int
    let totalRows: Int

    init(visibleFrame: CGRect, count: Int) {
        let cellW: CGFloat = 92.0
        let cellH: CGFloat = 80.0
        let padX: CGFloat = 16.0
        let overheadY: CGFloat = 140.0
        let margin: CGFloat = 12.0

        let availW = visibleFrame.width - 2 * margin
        let availH = visibleFrame.height - 2 * margin

        let maxColsByWidth = Int((availW - 2 * padX) / cellW)

        let limit = min(8, max(1, maxColsByWidth))
        let rowsMin = max(1, (count + limit - 1) / limit)
        let cols = min(limit, max(5, (count + rowsMin - 1) / rowsMin))
        let totalRows = (count + cols - 1) / cols
        let maxVisibleByHeight = max(1, Int((availH - overheadY) / cellH))
        let visRows = max(1, min(5, totalRows, maxVisibleByHeight))

        let panelW = CGFloat(cols) * cellW + 2 * padX
        let panelH = CGFloat(visRows) * cellH + overheadY

        // Anchor top-right in AppKit coordinates (origin bottom-left)
        let x = visibleFrame.maxX - margin - panelW
        let y = visibleFrame.maxY - margin - panelH

        self.panel = CGRect(x: x, y: y, width: panelW, height: panelH)
        self.columns = cols
        self.visibleRows = visRows
        self.totalRows = totalRows
    }
}


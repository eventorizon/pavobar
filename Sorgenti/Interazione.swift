import AppKit
extension Panel {
    @objc func moreInfo() { onIntent?(trusted ? .help : .consent) }
    func checkFocus() {
        if !NSApp.isActive && !shownMenu && !awaitingAction && !isPreview && !badge.dragging {close()}
    }
    @objc func chooseTile(_ sender:Tile) { options(sender.item) }
    func options(_ item:StatusItem, event:NSEvent? = nil) {
        guard !isPreview,!ending,!shownMenu,let tile=tiles.first(where:{$0.item.key==item.key}) else {return}
        let choices=Choices(item) { [weak self] intent in self?.onIntent?(intent) }
        choices.dividerID=dividerID
        let menu=NSMenu(title:item.name)
        choices.provide(menu)
        shownMenu=true
        withExtendedLifetime(choices) {
            if let e=event { NSMenu.popUpContextMenu(menu,with:e,for:tile) }
            else { menu.popUp(positioning:nil,at:CGPoint(x:tile.bounds.midX,y:0),in:tile) }
        }
        shownMenu=false
        checkFocus()
    }
}

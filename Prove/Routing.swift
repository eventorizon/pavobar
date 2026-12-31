func verifyRouting() {
    let bools = [false, true]

    for trusted in bools {
        for matched in bools {
            for visible in bools {
                for hasMenu in bools {
                    for canLaunch in bools {
                        for control in bools {
                            let entries = routing(trusted: trusted, matched: matched, visible: visible, hasMenu: hasMenu, canLaunch: canLaunch, control: control)

                            // Non vuoto
                            precondition(!entries.isEmpty, "Entries must not be empty")

                            // Termina con .refresh
                            precondition(entries.last == .refresh, "Entries must end with .refresh")

                            // Nessun duplicato
                            let uniqueCount = Set(entries).count
                            precondition(uniqueCount == entries.count, "Entries must not contain duplicates")

                            // .access se e solo se non trusted
                            let hasAccess = entries.contains(.access)
                            precondition(hasAccess == !trusted, ".access iff not trusted")

                            // .mirror se e solo se trusted && matched && hasMenu
                            let hasMirror = entries.contains(.mirror)
                            precondition(hasMirror == (trusted && matched && hasMenu), ".mirror iff trusted && matched && hasMenu")

                            // .window se e solo se canLaunch
                            let hasWindow = entries.contains(.window)
                            precondition(hasWindow == canLaunch, ".window iff canLaunch")

                            // .native se e solo se trusted && matched && visible
                            let hasNative = entries.contains(.native)
                            precondition(hasNative == (trusted && matched && visible), ".native iff trusted && matched && visible")

                            // .point se e solo se visible
                            let hasPoint = entries.contains(.point)
                            precondition(hasPoint == visible, ".point iff visible")

                            // .center se e solo se control
                            let hasCenter = entries.contains(.center)
                            precondition(hasCenter == (control), ".center iff control")

                            // Se presente .native, deve essere successivo a .mirror e .window se presenti
                            if let nativeIndex = entries.firstIndex(of: .native) {
                                if let mirrorIndex = entries.firstIndex(of: .mirror) {
                                    precondition(nativeIndex > mirrorIndex, ".native must come after .mirror")
                                }
                                if let windowIndex = entries.firstIndex(of: .window) {
                                    precondition(nativeIndex > windowIndex, ".native must come after .window")
                                }
                            }

                            // Se presente .center e .window, .center non deve essere prima di .window
                            if let centerIndex = entries.firstIndex(of: .center), let windowIndex = entries.firstIndex(of: .window) {
                                precondition(centerIndex >= windowIndex, ".center must not come before .window")
                            }
                        }
                    }
                }
            }
        }
    }
}

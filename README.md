# PavoBar

[Guida in italiano](LEGGIMI.md) · [Download 1.3 source](https://github.com/eventorizon/pavobar/archive/refs/tags/v1.3.0.zip) · [Report a compatibility issue](https://github.com/eventorizon/pavobar/issues)

![PavoBar and an illustrative menu with six tucked-away items](Media/pavobar-menu.jpg)

When a MacBook notch or a long application menu gets in the way, click the peacock near the clock. Hover over the name of a hidden app to reach the commands it exposes through macOS Accessibility.

**Version 1.3, build 7** runs locally in the menu bar. The interface is in Italian. The artwork above illustrates the menu with sample names.

## Build and open

This release contains **source code**. It targets macOS 13 or later and produces a universal app for Apple silicon and Intel. Earlier builds were tested on two Apple silicon Macs running macOS 15. Intel and macOS 13–14 remain untested.

1. Install Xcode with a matching macOS SDK and open Xcode once to finish setup. The tested build used Xcode 26.3 and Swift 6.2.4.
2. Unzip the [source archive](https://github.com/eventorizon/pavobar/archive/refs/tags/v1.3.0.zip). In Terminal, type `cd` followed by a space, drag the extracted folder into Terminal and press Return.
3. Review [install.sh](install.sh) and [compila.sh](compila.sh), then run

```sh
bash install.sh && open "$HOME/Applications/PavoBar.app"
```

The installer builds locally, signs the app ad hoc and checks its signature. It stops if the destination exists. It runs without sudo. There is no notarized binary in this release.

If Swift cannot import AppKit, check `xcrun swiftc --version` and your SDK. The installer prefers Xcode in `/Applications` when `DEVELOPER_DIR` is unset. You can point just this build to another Xcode installation.

```sh
DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" bash install.sh
```

## The first click

When permission is missing, PavoBar asks macOS to show its Accessibility request on first launch. You can postpone it. The app remembers the request for this build. To retry, choose **Abilita i menu… → Richiedi accesso**. If the system dialog does not appear, choose **Apri Impostazioni** to open **System Settings → Privacy & Security → Accessibility**. This is a powerful permission. Grant it only after reviewing the code. If needed, use **+**, press **⇧⌘G** and enter `~/Applications/PavoBar.app`. Reopen the peacock menu. You can browse a limited list without permission.

| Italian control | What it does |
| --- | --- |
| Icone raccolte | Lists tucked-away items by name. Hover to reveal available commands. |
| Mantieni nella barra | In an app’s submenu, move its original icon into view so live status changes remain visible. |
| Visibili nella barra → app → Raccogli nel pavone | Move the item back behind the divider. |
| Cerca nelle icone… | Opens the search grid. Type a name, use the arrows and press Return. Esc closes it. |
| Barra compatta | Toggles compact mode. Turn it off to rearrange items. Hold ⌘ and drag the icons you want to keep visible to the right of the divider. Keep the divider to the left of the peacock. |
| Apri al login | Offers optional startup at login. If macOS directs you to Login Items, add PavoBar only once. |
| Esci da PavoBar | Quits and releases the space in the menu bar. |

![PavoBar’s actual AppKit search grid with twelve example items](Media/pavobar-grid.png)

If the peacock is out of sight, open PavoBar again from Spotlight. Some apps draw custom panels and supply few or no accessible menu commands. Where possible, PavoBar offers the app window instead. For example, try **Apri la finestra di Tailscale**.

## How it works

When you request a move, PavoBar briefly expands the bar and simulates a Command-drag. Allow it to finish before moving the pointer. Some items are locked or may have too little space. In that case try the manual method under **Barra compatta**.

The app reads window metadata to locate status items and accounts for the camera cutout and other displays. It builds menus on demand, checks the target before sending an action and clears the menu after it closes. It does not record your screen, run a periodic capture loop, send telemetry or require an account.

Run the checks from a logged-in Mac desktop with `bash Prove/verifica.sh`. They cover action routing, layout, the notch, multiple displays, an example with 71 items and a read-only check of your local inventory. The login cases are simulated. [Test notes and limitations](TESTING.md)

## Update or remove

The default source build updates manually. [Optional Sparkle support](Aggiornamenti/README.md) is available for signed distributions. No public binary update feed is active.

Quit PavoBar first. Keep a backup of the old app outside the Applications folder before moving it out of the way. Build the new copy in the same location. macOS may ask you to authorize the new build again. Keep one login item. To uninstall, turn off startup at login, quit, remove the app and revoke its Accessibility entry. The bundle identifier `it.lucademarini.ventaglio` preserves the project's original internal name.

If PavoBar put a missing icon back within reach, you can buy me a coffee.

[![Buy me a coffee?](Media/coffee.svg)](https://buymeacoffee.com/lucadarkmah)

## Credits and license

Created by [Luca De Marini](https://www.lucademarini.com/thedarkmaster/). [Coat Check](https://github.com/coreyhaines31/coatcheck) by Corey Haines and [Overhang](https://github.com/nicglazkov/overhang) by Nicholas Glazkov informed the design. Both [original notices](Crediti/) ship with the app.

The code is available under the [MIT License](LICENSE). Luca De Marini retains the PavoBar name and logo. The license grants no trademark rights. You may show the original artwork when distributing an unmodified build or discussing PavoBar. Please give modified distributions their own name and artwork.

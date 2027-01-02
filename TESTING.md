# Testing PavoBar 1.3

## Repeat the checks

Use a logged-in Mac with an active desktop. Run these commands from the extracted source tree using the same developer tools as your build.

```sh
bash Prove/verifica.sh
app="$HOME/Applications/PavoBar.app"
codesign --verify --strict "$app"
lipo -archs "$app/Contents/MacOS/PavoBar"
```

The test script compiles into a temporary directory. It simulates the Accessibility prompt decision with isolated preferences, including postponement, a build change and revocation. It checks 64 combinations of available actions, 1,005 layout cases, a synthetic menu with 71 items, simulated login states, keyboard navigation and matching, displays left of the main screen and a camera cutout. The final check reads the current desktop's inventory. Counts depend on your setup. It does not choose commands from other apps or modify login items.

## Try it on your Mac

1. Open PavoBar and look for the peacock near the clock. If you have a camera cutout, check the right side.
2. Open **Cerca nelle icone…**, search for one of your apps and press Esc. The grid should close and the peacock should remain.
3. With Accessibility enabled, hover over a tucked-away status item with a standard menu. Compare its commands with the original. Press Esc. Custom panels may have no accessible commands.
4. Toggle **Barra compatta** off and back on. Check whether the time and essential controls still fit. Try opening an app with long menus and, if available, attach a second screen.
5. Quit PavoBar. Its button and divider should disappear. Your other apps should continue running.

The installed app also supports a read-only inventory check. Run `"$HOME/Applications/PavoBar.app/Contents/MacOS/PavoBar" --verifica`. When run in Terminal, macOS may apply a different Accessibility permission than when you open the app in Finder. Check the actual menu before drawing conclusions.

## Release checks

On a clean account, postpone the first Accessibility request and reopen the same build. Check that the app skips the automatic request. Use **Abilita i menu…** to grant access and reopen the menu. The system controls dialog visibility. Test **Mantieni nella barra** on an unlocked item with room to move, then **Raccogli nel pavone** on the same item. Check that the original icon responds. These steps require a person at the Mac.

The [optional updater tests](Aggiornamenti/README.md) are separate from the default build.

## Historical observations from 1.1

| Check | Result |
| --- | --- |
| Hardware | Apple silicon Mac Studio and MacBook, macOS 15 |
| App menus | Tailscale exposed 9 entries on one Mac and 6 on the other |
| Build | Universal arm64 and x86_64 with Xcode 26.3 |
| Installer | Fresh user folder with spaces worked. Existing destinations and dangling symlinks were refused. |
| Startup | Login entries checked on both Macs. A full logout and login was not part of this test. |

On one Mac Studio, 29 samples spaced about ten minutes apart over 280 minutes gave a median of **15.13 MiB** for PavoBar's single-process group in `systemstats`. A later `footprint` reading showed **23.66 MiB** for the process and a **26.28 MiB** peak since launch. These are different measurements taken at different times. They do not predict your memory use or establish a cause for any change in WindowServer.

To check the process on your own Mac with one copy running, use `/usr/bin/footprint --swapped --wired -f bytes -p "$(pgrep -x PavoBar)"`. Divide `phys_footprint` and `phys_footprint_peak` by 1,048,576 for MiB. Keep the full output local.

## If an item is missing

In a [compatibility report](https://github.com/eventorizon/pavobar/issues), include your macOS version, chip, display layout, the affected app and whether its item was visible or tucked away. Include Accessibility status, expected behavior and the shortest steps to reproduce it. Please leave out private window titles, credentials, personal information, raw logs and uncropped screenshots.

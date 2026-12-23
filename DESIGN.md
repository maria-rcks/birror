# Design

birror shows the camera and does nothing else, so its whole cost should be the camera's.

## Parts

- `app/` is the program. `sys.blood` declares every call to macOS once, `state.blood` holds what birror knows, `camera.blood`, `window.blood`, `menu.blood` and `shortcut.blood` do the work.
- `proof/` starts the same code as a second program, `birror-test.app`, which tests and measures. The app itself carries no tests.
- `tools/` builds, links, signs and measures.

The app has no Objective-C. `tools/messages.m` is some, but it only runs while linking, to compare birror's calls with the real classes. birror registers two classes with the Objective-C runtime when it starts: one receives clicks and window events, the other is a panel that hands over its keys.

## Before the click

Only the icon exists, and the shortcut if there is one. Window and camera session take memory that a waiting app doesn't need, so they don't exist yet. birror sleeps in macOS's event loop, without timers.

The icon is the split drop from `logo/mark.svg`, drawn from its path into 36×36 pixels. An SF Symbol took about half a megabyte more. Nearly all of the rest is AppKit itself: on macOS 27, birror needs 11.5 MB and a program with nothing but a letter in the menu bar 11.4.

## From the click to the picture

1. The camera framework is loaded, if this is the first time.
2. The camera is told to start, on its own queue, because it takes longest.
3. The panel is built and appears in the meantime, without making birror the active app. It is dark until the first picture.
4. `AVCaptureVideoPreviewLayer` shows the picture. macOS hands the camera's memory to the screen, and no frame passes through birror.

The camera runs at 1280×720, or at its full size when the picture is wider than 1280 pixels.

After closing, window and session stay ready for a minute, so the next click finds them. Then birror lets them go. The one timer for that runs only during this minute.

What macOS loaded for the first opening stays, because a program can't unload Apple's frameworks. So waiting has a second limit from then on. A second process for the mirror would avoid that and make the first click slower. That isn't worth it.

## Camera queue

The window only writes down what it wants: on or off, which camera, how large. A single job on the camera queue compares that with the session and changes what differs. Clicking quickly can't leave the camera running, because the last job always sees the last wish.

The camera runs only while the panel is visible. When macOS reports it covered, on another space or behind the lock screen, the camera stops.

## Hanging and pulled off

Up to 24 points from its place under the icon, the picture hangs there and closes with a click elsewhere. Farther away it stays until it is closed, on top of other windows unless that is switched off.

## Permission

Only the camera, asked for at the first click. macOS ties it to the signature, and an ad hoc signature normally names one exact build. `link.sh` therefore signs with a requirement that names the app, so updates keep the permission. Another program could claim the same name and inherit it.

**Plan for published versions, nothing of it exists yet:** a self-made certificate for code signing, kept as an encrypted file outside the repository, and [`rcodesign`](https://github.com/indygreg/apple-platform-rs) to sign with it on Linux, so no keychain is involved. The requirement then names birror and that certificate.

## Limits

| | Limit | birror | Hand Mirror 1.6 |
|---|---|---|---|
| Size on disk | 150 KB | 140 KB, 28 of them the app's icon | 5.6 MB |
| Memory while waiting, not opened yet | 12 MB | 11.5 MB | 43 MB |
| Memory while waiting, opened before | 16 MB | 13.8 MB after ten openings, 15.1 after listing the cameras too, all without a picture | |
| Processor while waiting | none | none | none |
| Processor while showing | | | |
| Click until the picture moves | | | |

Empty cells are not measured yet. The [README](README.md#numbers) says how the others were.

Without the camera, the first click takes 8.0 ms for the session, 5.7 for asking macOS about the permission and 18.8 for the window. An empty panel alone takes 12.9, so little of that is birror's.

- `tools/build-mac.sh` fails above 150 KB, if a declared call is in neither program, or if a selector isn't reached by its own name. That last one is a mistake of Blood 0.0.19 that sends messages under the wrong name.
- `tools/link.sh` fails above 150 KB on the Mac, or if a message doesn't fit the real class that gets it.
- `birror-test.app` fails above 12 MB before the first opening and above 16 MB after it, if ten openings add up, or if waiting takes processor time.

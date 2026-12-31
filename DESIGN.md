# Design

birror shows the camera and does nothing else, so its whole cost should be the camera's.

## Parts

- `app/` is the program, and `start/` the few lines that start it. `sys.blood` declares every call to macOS once, `state.blood` holds what birror knows, `camera.blood`, `window.blood`, `menu.blood` and `shortcut.blood` do the work.
- `proof/` starts the same code as a second program, `birror-test.app`, which tests and measures. The app itself carries no tests.
- `tools/` builds, links, signs and measures.

The app has no Objective-C. `tools/messages.m` is some, but it only runs while linking, to compare birror's calls with the real classes. birror registers two classes with the Objective-C runtime when it starts: one receives clicks and window events, the other is a panel that hands over its keys.

## Before the click

Icon and shortcut exist at once. Half a second later, if birror may use the camera, it builds the rest: session, chosen camera, size, preview layer and window. The camera stays off, and its light too, because only `startRunning` turns it on. From then on nothing is let go, and birror sleeps in macOS's event loop, without timers.

Without the permission there is only the icon until the first click. While macOS asks, birror builds everything that doesn't need the answer.

The icon is the split drop from `logo/mark.svg`, drawn from its path into 36×36 pixels. What can be seen of it is 24×32, in the middle, the same as the icons of its siblings. An SF Symbol took about half a megabyte more. Nearly all of the rest is AppKit itself: on macOS 27, birror needed 11.5 MB and a program with nothing but a letter in the menu bar 11.4. Copies that only get measured show a bowl, so that nobody takes them for the real one.

## From the click to the picture

1. The camera is told to start, on its own queue, because it takes longest.
2. The panel appears in the meantime, without making birror the active app. It is dark, and lights up within 0.12 seconds once the camera runs.
3. `AVCaptureVideoPreviewLayer` shows the picture. macOS hands the camera's memory to the screen, and no frame passes through birror.

The camera runs at 1280×720, or at its full size when the picture is wider than 1280 pixels.

An earlier version let go of window and session a minute after closing. That gave no memory back, because what macOS loaded for the camera stays. Speed goes before memory here.

## The icon

The tag of a status button changes after its first action: AppKit sets it to -1. birror once told the icon from the menu's entries by their tags, so only the first click ever worked. Now the icon has an action of its own.

## The log

Each step writes one line to macOS's log, after `birror: `: `click`, `window shown`, `camera starts`, `camera runs`, `first picture`, `click elsewhere`, `camera off`, and a click that does nothing says why. The time between them is what a click costs. `tools/times.py` makes a table of it, with how long the camera had rested before.

## The camera's rest

Three openings in one process, on the M2:

| The camera had rested | Click until it runs |
|---|---|
| for an unknown time, first opening since the start | 1.33 s |
| 2 seconds | 0.16 s |
| 9 minutes | 1.24 s |

So it isn't the first opening that is slow, but the first one after a rest, even with everything loaded. The time passes in macOS's camera service or in the camera itself. birror can't prepare for it: running a session without a camera after the launch took macOS 0.2 ms and did nothing, and running one with the camera turns its light on, which only an open mirror may do.

`run.sh --rest` measures how long a rest it takes, and `run.sh --formats` whether size or format make a difference. Neither has been run yet.

## Camera queue

The window only writes down what it wants: on or off, which camera, how large. A single job on the camera queue compares that with the session and changes what differs. Clicking quickly can't leave the camera running, because the last job always sees the last wish.

The camera runs only while the panel is visible. When macOS reports it covered, on another space or behind the lock screen, the camera stops.

## Hanging and pulled off

Only a hand can pull the picture off, not macOS moving windows by itself. Up to 24 points from its place under the icon, the picture hangs there and closes with a click elsewhere. Farther away it stays until it is closed, on top of other windows unless that is switched off.

## Permission

Only the camera, asked for at the first click. macOS ties it to the signature, and an ad hoc signature normally names one exact build. `link.sh` therefore signs with a requirement that names the app, so updates keep the permission. Another program could claim the same name and inherit it.

**Plan for published versions, nothing of it exists yet:** a self-made certificate for code signing, kept as an encrypted file outside the repository, and [`rcodesign`](https://github.com/indygreg/apple-platform-rs) to sign with it on Linux, so no keychain is involved. The requirement then names birror and that certificate.

## Limits

| | Limit | birror | Hand Mirror 1.6 |
|---|---|---|---|
| Size on disk | 150 KB | 140 KB, 28 of them the app's icon | 5.6 MB |
| Memory while waiting, without the permission | 12 MB | 11.6 MB | |
| Memory while waiting, camera loaded, before the first picture | none yet | 14.8 MB | |
| Memory while waiting, after a real picture | none yet | 40 MB | 43 MB |
| Processor while waiting | none | none | none |
| Processor while showing | | | |
| Permission given until the first picture ever | | 1.5 s | |
| Click until the window is there | | 8 to 21 ms | |
| Click until the camera runs, after minutes of rest | | 1.24 to 1.33 s | |
| Click until the camera runs, after 2 seconds of rest | | 0.16 s | |
| Click until the picture moves | | | |

Empty cells are not measured yet. [STATUS.md](STATUS.md#how-it-was-measured) says how the others were.

Without the camera, the session takes 8.0 ms, asking macOS about the permission 5.7 and the window 18.8. An empty panel alone takes 12.9.

- `tools/build-mac.sh` fails above 150 KB, if a declared call is in neither program, or if a selector isn't reached by its own name. That last one is a mistake of Blood up to 0.0.20 that sends messages under the wrong name.
- `tools/link.sh` fails above 150 KB on the Mac, or if a message doesn't fit the real class that gets it.
- `birror-test.app` reads the settings of whoever uses the Mac and never writes them. `run.sh` tries once more only if the bare application object took over 7 MB and the 12 MB startup limit was the only failed check. The test fails above 12 MB without the permission, if a click on the icon or elsewhere doesn't do what it should, if the camera runs when it shouldn't, if ten openings add up, or if waiting takes processor time.

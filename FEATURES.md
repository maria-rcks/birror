# Features

What people use in Hand Mirror, from its public pages, and what birror does with it. Hand Mirror 1.6 is what birror is measured against. Later versions are listed too, because they show what people asked for.

## Taken

| Hand Mirror | birror |
|---|---|
| One click in the menu bar shows the camera | the same |
| Closes with a click elsewhere or Escape | the same, while it hangs from the icon |
| Shortcut (1.5) | any keys with Command, Control or Option, none at first |
| Menu behind a right click (1.5) | on the icon and on the picture |
| Resizable window that stays on top (paid) | drag the picture off the menu bar |
| Own position on the screen (paid) | it remembers place and size |
| Zoom and shape of the picture (paid, in part) | any width and height; the picture fills the window |
| Choice of camera | shown when there is more than one, the iPhone included |
| Opening the app again shows the picture, for a full menu bar | the same, and it works from scripts: `open -a birror` |
| Center Stage (1.6), backgrounds and Reactions | macOS offers them in its own video menu for every app that shows the camera. Reactions to hand gestures are off until switched on there |

## Fixed from the start

Their release notes name these problems, so birror is built around them:

- The camera light stays on after closing. In birror one queue owns the camera and always ends in the state that was asked for last. The camera also stops when the picture is covered, on another space or behind the lock screen.
- The camera is gone after sleep, or was unplugged. birror looks for it again at the next click, and uses the default camera until the chosen one is back.
- The window opens outside the screen. macOS moves it back onto one.

## Left out

| Hand Mirror | Why |
|---|---|
| Snaps: photos to draw on | birror saves no pictures |
| Mic Check | not a mirror, and it needs a second permission |
| Buttons for Reactions | macOS has them |
| Masks such as a circle | the picture stays clean, and the size is free |
| Opening with a click on the notch | it needs a permission or an invisible window that is always there |
| Other icons | one is enough |
| Rotating the picture, fixed proportions | rare in a mirror |
| Arrow on the window | nothing on the picture |
| Purchases, tips, requests for reviews | none |

# Status

Version 0.1.0. Everything in [FEATURES.md](FEATURES.md) is written. Much of it hasn't been seen working yet.

## Tried

On an Apple M2 with macOS 27.3, by `link.sh` and `test.sh`:

- It links, signs and starts, and its messages fit the real classes.
- Its icon is in the menu bar, and without the permission it waits with 11.6 MB and no processor time.
- A shortcut can be registered, and a simulated press arrives.
- Clicks on the icon open and close it again and again, by `performClick:` and as mouse events, with an invisible window. In the first version only the first click worked: birror knew its icon by its tag, and AppKit changes that after the first action. That is fixed, and `test.sh` checks it.
- With the camera loaded it waits with 14.8 MB, the camera off and no processor time. After a real picture an earlier version kept 40 MB, nearly all of it macOS's camera code.
- **In real use, a few times:** the permission question, the picture, closing it, and the camera going off with it. A click elsewhere in another app closes it. The window came 8 to 21 ms after the click. The camera ran after 1.33 s the first time, after 0.16 s when it had rested for 2 seconds, and after 1.24 s when it had rested for 9 minutes.

On Linux, every build checks the size and that each declared call is in the program.

## Not tried yet

- **The picture in the current version:** that it fades in, and that the camera goes off with it.
- **What decides how long a rested camera takes,** and how long Hand Mirror takes after the same rest.
- **When the first picture is there,** some frames after the camera runs. macOS didn't say it in the first try. Also what showing it costs.
- **The window:** pulling it off, resizing it, and finding it again in the same place.
- **A second display,** also one that isn't Retina, where the icon's slit is a little soft.
- **Updates that keep the permission.** The signature is made for that.
- Choosing a camera, an iPhone as the camera, and unplugging one.
- Setting a shortcut in the app and pressing it, and opening at login.
- That the camera pauses when the picture is covered, on another space or behind the lock screen, and comes back after sleep.
- macOS 15 and 26, and any Mac other than the M2.

## Known limits

- There is no download. Whoever wants birror builds it.
- The signature is ad hoc, so another program could claim birror's name and inherit its permission. [DESIGN.md](DESIGN.md#permission) has the plan for a real key.
- If the menu bar is full, macOS hides the icon. Opening birror again, or `open -a birror`, then works like a click.

# Status

Version 0.1.0. Everything in [FEATURES.md](FEATURES.md) is written. Most of it hasn't been seen working yet.

## Tried

On an Apple M2 with macOS 27.3, by `link.sh` and `test.sh`:

- It links, signs and starts. All 159 messages it sends fit the real classes.
- Its icon is in the menu bar.
- While waiting it needs 11.5 MB and no processor time.
- Window and camera session are built and let go ten times, hidden, without adding up: 13.8 MB after the third time and after the tenth.
- A shortcut can be registered, and a press arrives. The press was simulated.
- It finds the cameras, and the camera stays off.

On Linux, every build checks the size and that each declared call is in the program.

## Not tried yet

- **The camera:** the permission question, the picture, mirroring, and that the camera goes off with the window. Also the time from the click to the picture, and what showing it costs.
- **The window:** closing it by a click, Escape or a click elsewhere, pulling it off, resizing it, and finding it again in the same place.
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
- Letting go of the window after a minute gave no memory back when tried without the camera. If it doesn't with the camera either, it goes.

# birror in detail

A mirror in the Mac's menu bar, written in [Blood](https://blood-lang.org). Click the icon and you see yourself. Click again, press Escape or click elsewhere, and the picture is gone and the camera is off.

Early work. [STATUS.md](../STATUS.md) says what has been seen working and what hasn't.

- Drag the picture off the menu bar to keep it on top while you work. Drag it back, and it hangs from the icon again.
- Right-click the icon or the picture to choose a camera, an iPhone included, to turn mirroring off, to set a shortcut, or to open birror at login.
- It asks for one permission, the camera. No accounts, no network, no recording, no saved pictures.

## How much smaller

Until its first picture birror needs 11 to 15 MB; after that, macOS keeps its own camera code in memory. The window is there 8 to 21 ms after a click. The camera follows after 0.16 s, or 1.3 s if it has rested for some minutes.

Measured on an Apple M2 with macOS 27.3. [STATUS.md](../STATUS.md) has the details.

## Build

You need a Mac with Apple silicon, macOS 15 or later and Apple's command line tools, and a Linux machine on x86-64 with Blood 0.0.22, LLVM 18 and Python 3. On Ubuntu 24.04:

```sh
sudo apt install clang-18 llvm-18 lld-18 python3
export PATH=/usr/lib/llvm-18/bin:$PATH
tools/build-mac.sh out/mac
```

Copy `out/mac` to the Mac. There:

```sh
./link.sh          # makes birror.app, and birror-test.app beside it
./test.sh          # 18 seconds, without a visible window or the camera
./run.sh --show    # opens the mirror ten times and measures it
python3 times.py   # what your own clicks took, from macOS's log
```

`--show` needs the camera permission first: open `birror.app` once and click its icon.

[FEATURES.md](../FEATURES.md) compares birror with Hand Mirror, and [DESIGN.md](../DESIGN.md) says how it works.

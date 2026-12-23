<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="birror" height="56">
</picture>

A mirror in the Mac's menu bar, written in [Blood](https://blood-lang.org). Click the icon and you see yourself. Click again, press Escape or click elsewhere, and the picture is gone and the camera is off.

Early work. [STATUS.md](STATUS.md) says what has been seen working and what hasn't.

- Drag the picture off the menu bar to keep it on top while you work. Drag it back, and it hangs from the icon again.
- Right-click the icon or the picture to choose a camera, an iPhone included, to turn mirroring off, to set a shortcut, or to open birror at login.
- It asks for one permission, the camera. No accounts, no network, no recording, no saved pictures.

## How much smaller

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/numbers-dark.svg">
  <img src="docs/numbers-light.svg" alt="Size on disk: birror 140 KB, Hand Mirror 1.6 5.6 MB, Hand Mirror 4 26 MB. Memory after a picture: birror 40 MB, Hand Mirror 1.6 43 MB." width="760">
</picture>

Until its first picture birror needs 11 to 15 MB; after that, macOS keeps its own camera code in memory. The window is there 8 to 21 ms after a click. The camera follows after 0.16 s, or 1.3 s if it has rested for some minutes.

Measured on an Apple M2 with macOS 27.3. [STATUS.md](STATUS.md) has the details.

## Build

You need a Mac with Apple silicon, macOS 15 or later and Apple's command line tools, and a Linux machine on x86-64 with Blood 0.0.20, LLVM 18 and Python 3. On Ubuntu 24.04:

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

[FEATURES.md](FEATURES.md) compares birror with Hand Mirror, and [DESIGN.md](DESIGN.md) says how it works.

## License

[MIT](LICENSE). [ORIGINS.md](ORIGINS.md) lists what was read to write birror, [THIRD-PARTY.md](THIRD-PARTY.md) what is inside the app.

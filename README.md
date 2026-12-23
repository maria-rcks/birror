<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="birror" height="56">
</picture>

A mirror in the Mac's menu bar, written in [Blood](https://blood-lang.org). Click the icon and you see yourself. Click again, press Escape or click elsewhere, and the picture is gone and the camera is off.

Early work: in its first real use the picture came, but a later click did nothing. [STATUS.md](STATUS.md) says what works.

- Drag the picture off the menu bar to keep it on top while you work. Drag it back, and it hangs from the icon again.
- Right-click the icon or the picture to choose a camera, an iPhone included, to turn mirroring off, to set a shortcut, or to open birror at login.
- It asks for one permission, the camera. No accounts, no network, no recording, no saved pictures.

## Numbers

| | birror | Hand Mirror 1.6 |
|---|---|---|
| Size on disk | 140 KB | 5.6 MB |
| Memory while waiting, never opened | 11 MB | not measured |
| Memory while waiting, after a real picture | 40 MB | 43 MB |
| Processor time in 10 seconds of waiting | none | none |

Nearly all of the 40 MB is macOS's own camera code, which stays loaded after the first picture. Since then birror gets everything ready soon after it starts, once it may use the camera, so that a click only has to start it. What that takes while waiting isn't measured yet. The tests fail above 150 KB, and above 12 MB without the camera permission.

One run each on an Apple M2 with macOS 27.3. The size is what `du` counts, the memory what macOS's `footprint` counts, and `ps` would show processor time from a hundredth of a second. Version 1.6 is from 2022; the App Store lists the current one, 4.0.6, with 25.8 MB. The first picture ever took birror 1.5 seconds after the permission was given, 0.9 of them until the camera itself delivered. Hand Mirror isn't measured there yet.

## Build

You need a Mac with Apple silicon, macOS 15 or later and Apple's command line tools, and a Linux machine on x86-64 with Blood 0.0.19, LLVM 18 and Python 3. On Ubuntu 24.04:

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
```

`--show` needs the camera permission first: open `birror.app` once and click its icon.

[FEATURES.md](FEATURES.md) compares birror with Hand Mirror, and [DESIGN.md](DESIGN.md) says how it works.

## License

[MIT](LICENSE). [ORIGINS.md](ORIGINS.md) lists what was read to write birror, [THIRD-PARTY.md](THIRD-PARTY.md) what is inside the app.

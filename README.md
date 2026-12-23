# birror

A mirror in the Mac's menu bar. Click the icon and you see yourself. Click again, press Escape or click elsewhere, and the picture is gone and the camera is off.

- Drag the picture off the menu bar to keep it on top while you work. Drag it back, and it hangs from the icon again.
- Right-click the icon or the picture to choose a camera, an iPhone included, to set a shortcut or to open birror at login.
- No accounts, no network, no recording, no saved pictures.

It needs macOS 15 or later on Apple silicon.

## What it costs

The app takes at most 150 KB on disk. While it waits it does no work and takes at most 12 MB of memory, or 16 MB once you have opened the mirror, because macOS keeps its camera and window code loaded from then on. The tests fail above these numbers.

## Build

birror is written in [Blood](https://blood-lang.org) 0.0.19. It compiles on Linux with clang 18, LLVM's tools and lld, and is linked on a Mac with Apple's command line tools:

```sh
tools/build-mac.sh out/mac    # on Linux
out/mac/link.sh               # on the Mac, after copying the folder there
```

`out/mac/test.sh` then runs the quiet tests, about 16 seconds without a window, focus or the camera. `out/mac/run.sh --show` measures the mirror itself.

[FEATURES.md](FEATURES.md) lists what it does and what it leaves out, [DESIGN.md](DESIGN.md) how it works, [ORIGINS.md](ORIGINS.md) where everything comes from.

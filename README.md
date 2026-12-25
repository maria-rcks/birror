<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="birror" height="56">
</picture>

A mirror in the Mac's menu bar, written in [Blood](https://blood-lang.org). Click the drop and you see yourself. Click again, and the camera is off.

Early work. No accounts, no network, no recording, no saved pictures.

## How much smaller

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/numbers-dark.svg">
  <img src="docs/numbers-light.svg" alt="Size on disk: birror 140 KB, Hand Mirror 1.6 5.6 MB, Hand Mirror 4 26 MB. Memory after a picture: birror 40 MB, Hand Mirror 1.6 43 MB." width="760">
</picture>

The window is there 8 to 21 ms after a click, the camera 0.16 s later, or 1.3 s if it has rested for some minutes. Measured on an Apple M2. [All numbers](STATUS.md)

## Build

```sh
tools/build-mac.sh out/mac   # on Linux, with Blood 0.0.22, LLVM 18 and Python 3
./link.sh                    # in that folder on the Mac: makes birror.app
```

[In detail](docs/guide.md) · [How it works](DESIGN.md)

## License

[MIT](LICENSE). [ORIGINS.md](ORIGINS.md) lists what was read to write birror, [THIRD-PARTY.md](THIRD-PARTY.md) what is inside the app.

## Portable checks and idle comparison

Run `(cd core && blood test)` with Blood 0.0.22 on Linux. This checks the
shortcut masks, click interval and event deadlines without loading AppKit.
Run from that directory to avoid checking the Mac workspace's objc dependency.

On a Mac, leave both apps idle in the same camera state and run
`tools/idle.sh "$(pgrep -x birror)" "$(pgrep -x 'Hand Mirror')"`.
Pass one pid per app. The script samples CPU time over a shared ten seconds
and then reports each memory footprint. It leaves both processes running.
Linux reports resident memory and coarser ps times, which cannot be compared
to Activity Monitor's footprint or used to prove zero CPU use.

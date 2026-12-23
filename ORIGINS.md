# Origins

Everything that was read to write birror, from the first day.

| Source | License | Used for |
|---|---|---|
| Hand Mirror's [website](https://handmirror.app), its [FAQ](https://handmirror.app/faq) and its [App Store page](https://apps.apple.com/us/app/hand-mirror/id1502839586?mt=12) with release notes, read on 2026-12-23 | public pages | the list in FEATURES.md, in our own words |
| [Blood](https://github.com/anomalyco/blood) 0.0.19, and 0.0.20 since it came out: guides, its `objc` package, and of the compiler `check/foreign.blood`, `llvm/runtime/trap_sites.blood` and the build command | MIT | the language, blocks that Objective-C can call, how nil is treated, and how `--strip-blame` works |
| clottr, a screenshot tool by the same authors | ours | calling macOS from Blood, building on Linux, signing, comparing messages with the real classes |
| [objc2](https://github.com/madsmtm/objc2) 0.3.2, its lists of Apple's methods for AppKit, AVFoundation, Core Graphics, Foundation, Quartz Core and Service Management | Zlib, Apache-2.0 or MIT | checking the shape of each call; nothing of it is in birror |

Hand Mirror was not taken apart. An installed copy was measured from outside, for its size, memory and processor time. None of its artwork or texts are here.

Knowledge of Apple's frameworks came with the author, an AI model (Claude), which was trained on public text. Nothing was copied from a program knowingly.

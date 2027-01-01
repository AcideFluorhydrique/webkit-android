# fdroid build: WPE WebKit 2.55.2.4

The [recipe](../fdroid/metadata/io.github.acidefluorhydrique.webkit.test.yml) built with `fdroid build --on-server` in F-Droid's own `buildserver-trixie` image, on GitHub's free runners (4 jobs), without ccache. [Run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/53142860963), commit 4930110.

The recipe itself is arm64. x86_64 is the same recipe with only the architecture changed, to have something the emulator can run.

| | arm64 | x86_64 |
|---|---|---|
| Download all sources | 8 min | 10 min |
| Tools and dependencies | 15 min | 24 min |
| WebKit | 70 min | 112 min |
| Package WebKit | 4 min | 8 min |
| APK | 4 min | 5 min |
| From the first download to the APK | 1 h 41 min | 2 h 39 min |

- F-Droid's scanner stopped nothing; it only removed `gradle-wrapper.jar`. It does not see the dependencies' sources, which are downloaded during the build: for those, see the [scan report](fdroid-scan-2.55.2.4.md).
- The arm64 APK is unsigned, 103,572,260 bytes, and has the same files as our own build of the same commit: 333 native libraries, none of them a52dec, libdca, librtmp, x264 or x265.
- It is not reproducible yet: the native libraries differ in content from our own build. The cause was not looked into.

## In the emulator (x86_64)

| | |
|---|---|
| H.264, HEVC, AV1, VP9, as a file and through MSE | all play, no dropped frames |
| AC-3 | plays |
| DTS | `canPlayType` says no, as with the prebuilt WebKit |
| YouTube | plays |
| Fullscreen, dark mode, tab button | fine |
| Crashes in the log | none |

Not checked: that sound comes out, and the arm64 APK on a real device.

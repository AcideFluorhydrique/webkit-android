# Build from source: baseline, WPE WebKit 2.55.2.4

arm64, upstream's Cerbero settings unchanged, on GitHub's free runners. [Run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/52616505793), commit bd3be40. Later changes are compared with this.

| | |
|---|---|
| Tools and dependencies | 21 min, the whole job |
| WebKit, with packaging | 90 min, one job; ccache hits 4%, so nearly a full build |
| APK | 6 min of Gradle |
| Disk in use after WebKit | 68 GB of 145 GB for the machine, 36 GB of it the work directory. The peak was not measured |
| WebKit packages | 205 MiB |
| APK | 98.9 MiB, 339 native libraries, `libWPEWebKit-2.0.so` 118.9 MiB unpacked |

The APK has the same files as the one made with Igalia's prebuilt WebKit. Of the 339 native libraries, 336 differ in content. The three that are identical are `libopenxr_loader.so` (prebuilt, from Maven Central), `libc++_shared.so` (from the NDK) and `libicudata_70.so` (only data).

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

## Without the GPL codecs and librtmp

The same build with [`0001-no-gpl-codecs-and-librtmp.patch`](../cerbero-patches/0001-no-gpl-codecs-and-librtmp.patch). [Run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/52827486977), commit 5e00c8c.

| | Baseline | Without |
|---|---|---|
| APK | 103,746,314 bytes | 103,563,072 bytes, 183 kB less |
| Native libraries | 339 | 333 |
| Recipes built | | 7 fewer: a52dec, libdca, librtmp, x264, x265 (3 variants) |
| Peak disk use of the machine | not measured | 70 GiB, of which 32 GB were in use before the build |

The six libraries that are gone: `liba52`, `libdca`, `librtmp` and the GStreamer plugins `a52dec`, `dtsdec`, `rtmp`. No other file differs by more than 2 kB. No GStreamer plugin that is left declares the GPL. The times cannot be compared, as this build had a warm ccache: 14 min for the dependencies and 15 min for WebKit, whole jobs.

### In the emulator

The same sources built for x86_64, [run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/53123776801), against the prebuilt WebKit, which has the GPL codecs, [run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/53123776660). Both at commit 021f3ee.

| | Prebuilt, with | From source, without |
|---|---|---|
| H.264, HEVC, AV1, VP9, as a file and through MSE | all play | all play |
| AC-3 | plays, with `a52dec` | plays, with FFmpeg (`libgstlibav`) |
| DTS | `canPlayType` says no | `canPlayType` says no |
| YouTube | plays | plays |

The DTS clip itself does not count: it failed in both because the test server does not answer range requests. That sound comes out was not checked, only that playback advances.

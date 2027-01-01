# F-Droid scan: WPE WebKit 2.55.2.4

[`scan.yml`](../.github/workflows/scan.yml) ran the scanner of fdroidserver 2.4.5 over the source of everything that the build uses: wpe-android with our changes, Cerbero, WebKit and each dependency, 102 components. [Run](https://github.com/AcideFluorhydrique/webkit-android/actions/runs/52616506025), [all findings](fdroid-scan-2.55.2.4.tsv).

**None of the findings is a prebuilt library that goes into the APK.** wpe-android has no findings. Of 6703 findings, 6624 are in directories of tests, examples or documentation, nearly all of them fuzzing and test data. The other 79:

| Component | Findings | What they are |
|---|---:|---|
| libtool | 29 | `._*` files that macOS left in the tarball, 239 bytes each |
| meson | 19 | Its test cases |
| wpewebkit | 16 | 9 files of `TestWebKitAPI`; 2 data files of WebCore for `<model>`; Skia's `perfhost` (2) and a test image; 2 `package.json` / `Cargo.toml` without a lock file |
| cerbero | 4 | `sed.exe` and its DLLs, for Windows |
| gettext, gettext-m4 | 4 | A test `.exe` and a small Java class each |
| libwebp | 2 | `swig/libwebp.jar` and a `build.gradle` that names jcenter; Cerbero does not build either |
| pkg-config-dist | 2 | `pkg-config` for macOS and Windows |
| fmt, harfbuzz, lame | 3 | A sitemap, a `Cargo.toml`, a project file for old Mac compilers |

The scanner only sees source trees. What the build downloads besides them:

| Download | From | Note |
|---|---|---|
| Android NDK r29 | dl.google.com | The recipe's `ndk:` field. fdroidserver installs it with sdkmanager, and r29 is in F-Droid's SDK transparency log |
| Gradle plugins, androidx, Material | Google Maven, Maven Central, Gradle plugin portal | |
| `openxr_loader_for_android` | Maven Central | An AAR with a native library, Apache-2.0. Cerbero builds the same loader from source |
| setuptools, packaging, pip | PyPI | For Cerbero's build tools |

No Rust: Cerbero turns it on for Linux targets, but not for Android.

## License

Not a scanner matter. Upstream's packages have a52dec and libdca, which are GPL-2.0-or-later. Together with OpenSSL 3, which is Apache-2.0, they would make the APK as a whole GPL-3.0-or-later. F-Droid accepts that, but we build without them: [`0001-no-gpl-codecs-and-librtmp.patch`](../cerbero-patches/0001-no-gpl-codecs-and-librtmp.patch). What that changes is in [the baseline report](baseline-2.55.2.4.md#without-the-gpl-codecs-and-librtmp).

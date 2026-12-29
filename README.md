[🇬🇧English](./README.md)  |  [🇹🇼中文](./README.zh.md)

---

# webkit-android

An experiment: can a WebKit browser for Android be built from source and meet [F-Droid's Inclusion Policy](https://f-droid.org/docs/Inclusion_Policy/)? The engine comes from Igalia's [WPE Android](https://github.com/Igalia/wpe-android).

**This is only a test for now.** It is unofficial and not affiliated with Apple, the WebKit project or Igalia.

## Progress

- [x] 1. Build MiniBrowser with the prebuilt WPE WebKit and try it on a real device
- [ ] 2. Build WPE WebKit from source with [Cerbero](https://github.com/Igalia/wpe-android-cerbero) (arm64)
- [ ] 3. Run the F-Droid scanner and list what has to be replaced
- [ ] 4. Make it usable day to day: tabs, bookmarks, downloads

## Build

Actions → **Build MiniBrowser** → Run workflow. Download `webkit-android-test-arm64` from the finished run, unzip it and install the APK. It needs an arm64 device with Android 12 or later.

Each build is signed with a temporary debug key, so uninstall the old version before installing a new one.

## What is changed

[`scripts/prepare.py`](scripts/prepare.py) only sets the application ID, app name and version code, and limits the build to arm64. Everything else is upstream's MiniBrowser.

## License

The contents of this repository are under [LGPL-2.1](LICENSE), like WPE Android. WebKit, GStreamer and the other dependencies keep their own licenses.

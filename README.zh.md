[🇬🇧English](./README.md)  |  [🇹🇼中文](./README.zh.md)

---

# webkit-android

測試能不能在 Android 上做出一個用 WebKit 的瀏覽器，並從原始碼編譯，最後符合 [F-Droid 的收錄政策](https://f-droid.org/docs/Inclusion_Policy/)。引擎來自 Igalia 的 [WPE Android](https://github.com/Igalia/wpe-android)。

**目前只是實驗。** 這是非官方專案，與 Apple、WebKit 專案和 Igalia 無關。

## 進度

- [x] 1. 用預編譯的 WPE WebKit 編出 MiniBrowser，在實機上試用
- [x] 2. 用 [Cerbero](https://github.com/Igalia/wpe-android-cerbero) 從原始碼編譯 WPE WebKit（arm64）
- [x] 3. 用 F-Droid scanner 掃描，列出要替換的東西：[報告](reports/fdroid-scan-2.55.2.4.md)
- [x] 4. 寫好 F-Droid [配方](fdroid/metadata/io.github.acidefluorhydrique.webkit.test.yml)，用 `fdroid build` 編譯成功：[報告](reports/fdroid-build-2.55.2.4.md)。還沒有提交給 F-Droid
- [ ] 5. 做成能日常使用的瀏覽器：分頁、書籤、下載

## 編譯

Actions → **Build MiniBrowser** → Run workflow。完成後在該次執行的頁面下載 `webkit-android-test-arm64`，解壓縮後安裝 APK。需要 Android 12 以上的 arm64 裝置。

每次編譯都用臨時的 debug 金鑰簽名，所以裝新版前要先移除舊版。

## 改了什麼

[`scripts/prepare.py`](scripts/prepare.py) 會改 application ID、App 名稱、版本號，限定只編 arm64，並套用 [`patches/`](patches)：讓 MiniBrowser 有分頁、下載和能用的「停止」。其他都是上游的 MiniBrowser。

## 授權

本 repo 的內容採 [LGPL-2.1](LICENSE)，與 WPE Android 相同。WebKit、GStreamer 及其他依賴依各自的授權。

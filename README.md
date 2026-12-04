# SpeedCoach OC Pro (Native iOS · SwiftUI)

原生 iOS 17+ (SwiftUI) 版本的 **SpeedCoach OC Pro**，完整移植自 [kg113221-dev.github.io/speedcoach](https://kg113221-dev.github.io/speedcoach/)，專為獨木舟 (OC)、龍舟及水上競速訓練設計。

## 核心功能
- **雙訓練模式**：支援 **自由划 (Just Row)**（含每 500M 自動彈出分段提示與音效）及 **間歇衝刺 (Interval)**（可設定組數、衝刺距離與組間休息；休息階段不計有效距離與報告數據）。
- **4 級靈敏度 CoreMotion 單峰遲滯 SPM 引擎**：內建 `G → m/s²` (`× 9.80665`) 換算、低通重力分離、帶通平滑、0.45× 門檻單峰遲滯防雙計與不應期保護，並提供即時示波器波幅條（極高 / 高 / 中 / 低四級，預設持久化保存）。
- **4.5 秒滑動視窗 CoreLocation 背景 GPS**：支援背景定位 (`UIBackgroundModes: location`)、精度過濾 (`≤ 35m`)、4.5 秒滑動視窗速度計算與平滑、有效階段累計距離與 500M 配速換算。
- **AVAudioEngine 節拍器與提示音**：背景混音播放 (`AVAudioSession .playback + .mixWithOthers`)，支援 20–120 SPM 手動節拍器、5 秒倒數起槳音效、500M 分段與衝刺完成提示音。
- **1.5 秒長按防水鎖定**：鎖定期間保持所有訓練數據完全無遮擋顯示，底部長按 1.5 秒平滑填滿解鎖，防止水花誤觸。
- **4 頁訓練分析報告**：
  1. **總結**：有效距離、有效時間、配速、均速、均頻及 CSV / GPX 匯出。
  2. **數據與 MapKit 地圖**：原生 MapKit 紅色有效航跡 (`#ff2a3c`) 縮圖與全螢幕互動地圖（標準 / 衛星 / 混合圖層切換），以及 9 項核心數據。
  3. **分段數據**：自由划支援 100m / 500m 切換；間歇衝刺顯示各組獨立衝刺成績。
  4. **雙指縮放速度圖表**：速度 vs 時間、速度 vs 距離雙圖表，支援雙指捏合放大 (1x–12x)、拖曳平移與 SPM 曲線疊加開關。
- **本機歷史紀錄與匯出**：自動本機儲存每筆訓練紀錄，支援滑動刪除及一鍵分享匯出 **CSV** 與 **GPX 1.1** 檔案。

## 遠端編譯 `.ipa` (GitHub Actions)
每次推送至 `main` 或於 Actions 頁面手動觸發 `Build SpeedCoachOCPro IPA`，GitHub Actions (`macos-15`) 會自動編譯並打包未簽章可側載的 `SpeedCoachOCPro.ipa`（位於 Workflow Run 的 Artifacts 區域，可供 AltStore / SideStore / Sideloadly / Xcode 簽章安裝）。

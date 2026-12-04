# 滑滑整理（PhotoSwipe）

用左滑 / 右滑整理 iPhone 相簿的 SwiftUI App。

- **右滑（或按 ♥）**：保留，之後不會再出現
- **左滑（或按 ✕）**：放進「待刪除」清單（還沒真的刪）
- **↶ 復原**：撤回上一步
- **右上角垃圾桶**：檢視待刪除的照片，點一下可以救回，按「刪除 N 張照片」才真正刪除
  - iOS 會跳出系統確認視窗，照片會移到「最近刪除」，30 天內可復原
- 進度會自動存起來，關掉 App 下次打開會接著滑
- 左上角選單：切換「由新到舊 / 由舊到新」、重新讀取相簿、重設已保留紀錄
- 支援 iCloud 照片（會自動下載）
- **影片模式**：上方切換「照片 / 影片」
  - 卡片上的影片會自動靜音循環播放，並顯示長度和檔案大小
  - 點一下全螢幕播放（有聲音）
  - 待刪除清單會顯示總共可以釋放多少空間

需求：iOS 17 以上、Xcode 15 以上。


## 檔案

```
PhotoSwipe/
├─ project.yml                 XcodeGen 設定（含相簿權限說明文字）
└─ PhotoSwipe/
   ├─ PhotoSwipeApp.swift      App 進入點
   ├─ ContentView.swift        依權限狀態切換畫面
   ├─ PhotoLibraryManager.swift 相簿讀取、保留/刪除邏輯、進度儲存
   ├─ SwipeScreen.swift        主畫面（卡片堆疊、按鈕、選單）
   ├─ SwipeCardView.swift      可拖曳的照片卡片
   ├─ AssetImageView.swift     載入照片圖片
   ├─ VideoViews.swift         影片模式（自動靜音循環、全螢幕播放）
   └─ TrashView.swift          待刪除清單
```

## 有 Mac：用 Xcode

把整個 `PhotoSwipe` 資料夾複製到 Mac 上，然後擇一：

### 方法 A：XcodeGen（最快）

```sh
brew install xcodegen
cd PhotoSwipe
xcodegen generate
open PhotoSwipe.xcodeproj
```

### 方法 B：手動建專案

1. Xcode → File → New → Project → iOS **App**，Interface 選 **SwiftUI**，名稱 `PhotoSwipe`
2. 刪掉 Xcode 自動產生的 `ContentView.swift` 和 `PhotoSwipeApp.swift`
3. 把 `PhotoSwipe/PhotoSwipe/` 裡的 8 個 `.swift` 檔拖進專案
4. 點專案 → Target → **Info** 頁籤，新增一列：
   - Key：`Privacy - Photo Library Usage Description`
   - Value：`需要讀取你的相簿，才能讓你滑動整理照片。`
5. Target → General → Minimum Deployments 設成 iOS 17.0
6. 如果編譯出現 Swift 6 並行（concurrency）相關錯誤：Build Settings → 搜尋 `Swift Language Version` → 改成 **Swift 5**

### 裝到自己的 iPhone

1. iPhone 用線接上 Mac，iPhone 開啟「設定 → 隱私權與安全性 → 開發者模式」
2. Xcode → Target → **Signing & Capabilities** → Team 選你的 Apple ID（免費帳號即可）
3. 如果 Bundle Identifier 衝突，把 `com.example.photoswipe` 改成獨一無二的名稱
4. 上方選你的 iPhone，按 ▶ 執行
5. 第一次要到 iPhone「設定 → 一般 → VPN 與裝置管理」信任你的開發者憑證

> 免費 Apple ID 安裝的 App 7 天後會失效，重新從 Xcode 安裝一次即可。
> 模擬器也能跑，但模擬器相簿只有幾張範例照片，可以把照片拖進模擬器視窗來測試。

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

需求：iOS 17 以上、Xcode 15 以上。

[![Build IPA](https://github.com/LAZYMAOUSE/PhotoSwipe/actions/workflows/build.yml/badge.svg)](https://github.com/LAZYMAOUSE/PhotoSwipe/actions/workflows/build.yml)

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
   └─ TrashView.swift          待刪除清單
```

## 只有 Windows：用 GitHub Actions 編譯

### 1. 推到 GitHub、自動編譯

1. 在 GitHub 建一個新的 repo（例如 `PhotoSwipe`）
2. 在 `PhotoSwipe` 資料夾（就是有 `project.yml` 的這層）執行：
   ```powershell
   git init -b main
   git add .
   git commit -m "PhotoSwipe"
   git remote add origin https://github.com/<你的帳號>/PhotoSwipe.git
   git push -u origin main
   ```
3. 到 GitHub repo 的 **Actions** 頁籤，等「Build IPA」跑完（約 3–6 分鐘，綠色勾勾）
4. 點進那次執行，最下面 **Artifacts** 下載 `PhotoSwipe-ipa`，解壓縮得到 `PhotoSwipe.ipa`

之後每次 push 到 `main` 都會重新編譯；也可以在 Actions 頁面按 **Run workflow** 手動執行。

### 2A. 用 Sideloadly 安裝（Windows）

1. 安裝 [iTunes（官網版，不要 Microsoft Store 版）](https://www.apple.com/itunes/) 和 [Sideloadly](https://sideloadly.io/)
2. iPhone 接上電腦，在 iPhone 上按「信任這部電腦」
3. 打開 Sideloadly，把 `PhotoSwipe.ipa` 拖進去，輸入 Apple ID，按 **Start**
4. iPhone：「設定 → 一般 → VPN 與裝置管理」信任你的 Apple ID
5. iOS 16 以上還要開「設定 → 隱私權與安全性 → 開發者模式」

> 免費 Apple ID：7 天後失效，要重新用 Sideloadly 安裝；最多同時 3 個側載 App。

### 2B. 用 SideStore 安裝（推薦，之後不用再接電腦）

SideStore 第一次要用電腦安裝，之後在 iPhone 上就能自己安裝 IPA、每 7 天續簽。
安裝流程常更新，請以官方文件為準：<https://docs.sidestore.io>

1. 先裝好 SideStore（一次性，需要 Windows + 傳輸線）：
   - 安裝 iTunes（官網版）
   - 照官方文件用安裝工具（目前是 iloader）把 SideStore 裝到 iPhone，並放好配對檔（pairing file）
   - iPhone 信任 Apple ID 描述檔、開啟「開發者模式」
   - 從 App Store 安裝官方文件指定的 VPN App（目前是 LocalDevVPN）
2. **加入來源（只要做一次）**：SideStore → **Sources** → **＋** → 貼上
   ```
   https://github.com/<你的帳號>/PhotoSwipe/releases/latest/download/source.json
   ```
   （repo 必須是 **Public**，SideStore 才下載得到）
3. 開啟 VPN App 並連線 → 在來源裡找到「滑滑整理」→ 按 **FREE** 安裝
4. 之後每次 push 到 `main`，GitHub 會自動編譯新版，SideStore 的 **My Apps** 會出現更新
5. 每 7 天：開 VPN → 開 SideStore → **Refresh All**（可用「捷徑」自動化定期執行）

不想加來源的話，也可以在 iPhone 的 Safari 打開 repo 的 **Releases** 頁面，
下載 `PhotoSwipe.ipa` → 分享 → 選 SideStore 安裝。

> 免費 Apple ID 最多 3 個側載 App，SideStore 自己就佔 1 個。

### 2C. 用 LiveContainer 執行（iPhone 上）

如果你已經透過 SideStore / AltStore 裝好 [LiveContainer](https://github.com/LiveContainer/LiveContainer)：

1. 把 `PhotoSwipe.ipa` 傳到 iPhone（AirDrop 不行的話用 iCloud 雲碟 / Google Drive 存到「檔案」App）
2. 開 LiveContainer → 右上角 **＋** → 選 `PhotoSwipe.ipa`
3. 點 App 執行

注意：
- App 在 LiveContainer「裡面」執行，相簿權限是授權給 LiveContainer 本身，要求權限時的提示文字也是 LiveContainer 的
- 不佔 3 個側載 App 的名額，裝在裡面的 App 也不用每 7 天重裝（只要 LiveContainer 本身有持續續簽）
- 若一要求相簿權限就閃退，代表你那版 LiveContainer 不支援，改用 Sideloadly 安裝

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
3. 把 `PhotoSwipe/PhotoSwipe/` 裡的 7 個 `.swift` 檔拖進專案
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

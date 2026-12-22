# g300s：Logitech G300s 內建記憶體設定工具（macOS）

[English](README.md) | **繁體中文**

Logitech 已經不再為 macOS 提供 G300s 的設定軟體。這個專案提供一個 macOS **App「G300s 設定」**和一支**命令列工具 `g300s`**，直接透過 IOKit 讀寫滑鼠內建記憶體裡的 3 個設定檔（LED、回報率、DPI、9 顆按鍵）。寫進滑鼠後設定跟著滑鼠走，換電腦、拔插都有效，不用常駐程式。

- 支援裝置：Logitech G300 / G300s（USB `046d:c246`，兩者協定相同）
- 只用 IOKit（`IOHIDManager`），不需要 hidapi、kext 或 sudo
- 以 `kIOHIDOptionsTypeNone` 開啟裝置，不會獨佔滑鼠，使用中滑鼠照常可用
- 協定細節見 `research.md`（參考 libratbag `src/driver-logitech-g300.c`，MIT）

目前版本可以改**按鍵**；LED、回報率、DPI 只會讀出顯示，寫入時原樣保留。

![G300s 設定 App 畫面](docs/screenshot-zh.png)

## App：G300s 設定

需要 macOS 13 以上（Apple Silicon 與 Intel 皆可）。

介面有繁體中文和英文，跟著系統語言切換：偏好語言是中文就顯示繁體中文，其他語言顯示英文。命令列工具 `g300s` 也一樣，另外會優先看 `LANG`／`LC_ALL`。

### 下載

到 [Releases](https://github.com/khmer-chi/g300s-mouse-tool/releases) 下載 `G300s-Config-<版本>.zip`，解壓縮後把「G300s 設定」拖進「應用程式」資料夾。

### 第一次打開

Release 裡的 App 已經用 Developer ID 簽章，也通過 Apple 公證，可以直接雙擊打開。第一次打開時 macOS 會問「確定要打開從網路下載的 App 嗎？」，按「打開」就好。

自己用 `scripts/build-app.sh` 編譯的版本：鑰匙圈裡有 Developer ID 就會用它簽章，沒有就改用 ad-hoc 簽章。ad-hoc 版第一次要在 Finder 對 App 按右鍵 →「打開」，而且每次重新編譯，「輸入監控」權限都要重新開一次。

### 輸入監控權限

G300s 的設定通道和滑鼠的「鍵盤」介面在同一個 USB 介面上，macOS 規定要有「輸入監控」權限才能讀寫（App 不會記錄你的輸入）。第一次打開時：

1. App 會顯示說明，按「打開系統設定」，會直接開到 **隱私權與安全性 → 輸入監控**
2. 把「G300s 設定」的開關打開（沒看到就按「＋」加入這個 App）
3. 回到 App 按「重新整理」；若仍讀不到，結束 App（⌘Q）再打開

### 使用方式

- 上方分頁切換設定檔 1／2／3，「使用中」標示滑鼠目前用的那個；下面顯示 LED 顏色、回報率、DPI 檔位（底線粗體 = 預設檔位）。
- 每顆按鍵一列，選單選動作：左／右／中鍵、上一頁、下一頁、滑鼠鍵 6–9、DPI 上調／下調／循環／Shift／預設、切換設定檔、停用、鍵盤快捷鍵。選「鍵盤快捷鍵…」後可用 ⌃ ⌥ ⇧ ⌘ 按鈕加按鍵選單設定，或按「錄製」直接在鍵盤按下組合鍵。
- 左邊的滑鼠圖可以點按鍵標籤，對應的列會被選取；改過的按鍵會以橘色標示並列出原本的設定。
- **套用到滑鼠**：確認後先自動備份到 `~/.g300s-backups/`，寫入、等 0.5 秒、讀回比對，顯示結果。若某個設定檔沒有任何按鍵是「左鍵」，App 不允許套用（避免滑鼠無法點擊）。
- **還原變更**：放棄還沒套用的修改。
- **匯出備份…**：把滑鼠目前的 3 個設定檔存成 JSON（與 CLI 的備份格式相同）。
- **從備份還原…**：把備份載入編輯畫面並標出差異，確認後按「套用到滑鼠」才會寫入。
- **切換到此設定檔**：讓滑鼠立即改用目前分頁的設定檔（不改動記憶體）。

### 自己編譯 App

需要 Xcode（Swift 5.9 以上；只有 Command Line Tools 時會改成只編本機架構）。

```sh
git clone https://github.com/khmer-chi/g300s-mouse-tool.git
cd g300s-mouse-tool
scripts/build-app.sh            # 可加版本號：scripts/build-app.sh 1.0.1
# 產出：build/G300s Config.app、build/G300s-Config-1.0.0.zip
open "build/G300s Config.app"
```

## 命令列工具 g300s

### 編譯

需要 Xcode 或 Command Line Tools（Swift 5.9 以上）。

```sh
git clone https://github.com/khmer-chi/g300s-mouse-tool.git
cd g300s-mouse-tool
swift build -c release --product g300s
# 執行檔：.build/release/g300s
# 想放進 PATH：
cp .build/release/g300s /usr/local/bin/   # 或 ~/.local/bin/
```

單元測試（只測編碼／解碼／讀改寫邏輯，不碰滑鼠）：

```sh
swift test
```

### 權限設定（輸入監控）

G300s 的設定通道和「鍵盤」介面在同一個 USB 介面上，macOS 會要求「輸入監控」權限。第一次執行若看到：

```
錯誤：無法開啟滑鼠（IOHIDDeviceOpen 回傳 0xE00002E2 kIOReturnNotPermitted）
```

請：

1. 打開 **系統設定 → 隱私權與安全性 → 輸入監控（Input Monitoring）**
2. 按「＋」加入你用的終端機 App（Terminal、iTerm2、Ghostty、VS Code…），開關打開（App 和終端機的權限是分開的）
3. **完全結束（⌘Q）終端機再重新打開**，重跑指令

不需要、也不要用 `sudo`。

如果出現 `0xE00002C5`（被獨佔），通常是 Karabiner-Elements 對這隻滑鼠開了 Modify events，到 Karabiner 的 Devices 分頁暫時取消勾選即可。

### 哪顆實體按鍵是哪個 G 編號

| 名稱 | 位置 |
|---|---|
| `left` | 左鍵 |
| `right` | 右鍵 |
| `middle` | 滾輪按下 |
| `G4` | 左鍵外側邊緣，**後**面那顆（靠手掌） |
| `G5` | 左鍵外側邊緣，**前**面那顆（靠線） |
| `G6` | 右鍵外側邊緣，**後**面那顆 |
| `G7` | 右鍵外側邊緣，**前**面那顆 |
| `G8` | 滾輪後方中線，**後**面那顆 |
| `G9` | 滾輪後方中線，**前**面那顆（緊貼滾輪） |

滾輪上下捲動無法重新指定。

### 使用方式

#### 讀取目前設定（唯讀）

```sh
g300s read          # 人看的格式
g300s read --json   # JSON
```

#### 備份

```sh
g300s backup ~/g300s-backup.json
```

備份檔是 JSON，內含 3 個設定檔各 35 bytes 的原始資料（hex）與時間。

#### 改按鍵

```sh
# 先用 --dry-run 看會改哪些 bytes（不寫入）
g300s set --profile 1 --button G4 --action left --dry-run

# G4 改成左鍵、G5 改成右鍵（可一次改多顆，--button / --action 成對）
g300s set --profile 1 --button G4 --action left --button G5 --action right

# 設定檔 3 的 G6/G7/G9 從 Ctrl-C/V/X 改成 Mac 的 ⌘C/⌘V/⌘X
g300s set --profile 3 --button G6 --action key:cmd+c --button G7 --action key:cmd+v --button G9 --action key:cmd+x

# 其他例子
g300s set --profile 2 --button G8 --action key:cmd+shift+tab
g300s set --profile 2 --button G9 --action disabled
```

`set` 的流程：

1. 讀出 3 個設定檔，只改指定按鍵的 3 個 bytes，其他 bytes（含不明位元）全部保留
2. 檢查：改完後該設定檔一定要還有一顆是「純左鍵」，否則拒絕寫入
3. 自動備份目前內容到 `~/.g300s-backups/<時間>.json`
4. 寫入，等 0.5 秒後讀回比對，不一致會報錯並告訴你怎麼還原

可用的動作：

| 動作 | 意義 |
|---|---|
| `left` `right` `middle` | 左／右／中鍵 |
| `back` `forward` | 上一頁／下一頁（= `button4` / `button5`） |
| `button4` … `button9` | 滑鼠鍵 4–9（可再交給 Karabiner 等軟體處理） |
| `dpi-up` `dpi-down` `dpi-cycle` | DPI 上調／下調／循環 |
| `dpi-shift` | 按住暫時切到 Shift DPI |
| `dpi-default` | 回到預設 DPI |
| `profile-cycle` | 切換設定檔 |
| `disabled` | 停用 |
| `key:<組合鍵>` | 鍵盤快捷鍵，例如 `key:cmd+c`、`key:ctrl+shift+tab`、`key:f5`、`key:ctrl`（只按修飾鍵） |

組合鍵：修飾鍵 `ctrl` `shift` `alt`/`opt` `cmd`，右側版本 `rctrl` `rshift` `ralt` `rcmd`，可任意組合，再加**一個**一般鍵（放最後）：`a`–`z`、`0`–`9`、`f1`–`f24`、`left` `right` `up` `down`、`space` `enter` `esc` `tab` `backspace` `delete` `home` `end` `pageup` `pagedown`、`minus` `equal` `comma` `period` `slash` 等，或 `0xNN` 直接給 HID usage。完整清單：`g300s actions`。滑鼠一顆鍵只能送一組按鍵，不支援巨集序列。

#### 還原

```sh
g300s restore ~/.g300s-backups/20261218-091500.json --dry-run   # 先看差異
g300s restore ~/.g300s-backups/20261218-091500.json             # 寫回 3 個設定檔
g300s restore my-backup.json --profile 2                         # 只還原設定檔 2
```

只會寫入和滑鼠目前內容不同的設定檔；寫入前同樣會先自動備份，寫完讀回驗證。

#### 切換設定檔

```sh
g300s switch-profile 3
```

（不寫入記憶體，只是切換目前使用的設定檔，效果等同按「切換設定檔」鍵。）

## 已知不確定的地方

- LED byte 的高 5 bits、DPI byte 的 bit 4–6、DPI Shift byte 的意義沒有完整文件，工具一律原樣保留。
- `switch-profile`（App 的「切換到此設定檔」）尚未在實機驗證。
- 參考的 ratslap 在寫入前會送一串「進入編輯模式」指令；本工具照 libratbag 直接寫入，寫後讀回比對。若讀回不一致再研究。

## 免責與授權

- 本專案與 Logitech 無關，非官方工具。「Logitech」「G300s」為其各自所有者的商標。
- 寫入滑鼠內建記憶體有風險，請先用 App 的「匯出備份…」或 `g300s backup` 備份；使用本工具造成的任何問題自行負責。
- 授權：MIT（見 `LICENSE`）。協定參考 libratbag（MIT）。


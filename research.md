# Logitech G300s 自製設定工具：研究筆記

研究日期：2026-12-18。本文件只做研究，沒有對滑鼠送過任何 HID report（只用 `hidutil list`、`ioreg` 唯讀查看）。

## 0. 本機實測（唯讀）

- 機器：Apple Silicon（arm64），macOS 26.6.1（Darwin 25）。
- 裝置：`G300s Optical Gaming Mouse`，VID `0x046D`（1133）／PID `0xC246`（49734），bcdDevice `0x7003`（VersionNumber 28675）。
- macOS 看到兩個 HID 介面（`ioreg -r -c AppleUserUSBHostHIDDevice -l`）：

| 介面 | Primary usage | DeviceUsagePairs | 報告長度 | 用途 |
|---|---|---|---|---|
| 0 | GenericDesktop / Mouse (1/2) | 1/2、1/1 | Input 7，Feature 0 | 一般滑鼠報告（16 顆按鍵、16-bit X/Y、滾輪） |
| 1 | GenericDesktop / Keyboard (1/6) | 1/6、**0xFF80/0x80** | Input 7，Output 1，**Feature 35** | 按鍵設成鍵盤鍵時從這裡送出；**設定用的 Feature report 也在這裡** |

介面 1 的 Report Descriptor（本機讀到的原始內容）解碼重點：

```
05 01 09 06 A1 01 85 01 ...            Keyboard 集合，Report ID 0x01（modifier bitmap + 5 個按鍵陣列）
06 80 FF 09 80 A1 01                   廠商集合 UsagePage 0xFF80 / Usage 0x80
  85 80 ... 95 04 81 02                Input  Report 0x80，4 bytes（用途不明）
  85 F0 ... 95 03 B1 02                Feature Report 0xF0，3 bytes 資料（＋ID 共 4）
  85 F1 ... 95 01 B1 02                Feature Report 0xF1，1 byte
  85 F2 ... 95 01 B1 02                Feature Report 0xF2，1 byte
  85 F3 ... 95 22 B1 02                Feature Report 0xF3，34 bytes（＋ID 共 35）= 設定檔 1
  85 F4 ... 95 22 B1 02                Feature Report 0xF4 = 設定檔 2
  85 F5 ... 95 22 B1 02                Feature Report 0xF5 = 設定檔 3
```

這與 libratbag／ratslap 的協定完全一致（ratslap 用 libusb 直接對 interface 1 做 SET_REPORT / GET_REPORT，`wIndex=0x0001`）。

## 1. G300 / G300s 的差別

- 兩者 USB VID:PID 相同（`046d:c246`），功能相同，只差外觀與名稱。
  - ratslap README：「The Logitech G300 and G300s differ only by name and physical appearance, otherwise they are functionally (and USB VID:PID) identical.」 https://github.com/krayon/ratslap （README.md「Usage」段）
  - libratbag 裝置檔只登記一個 PID：`data/devices/logitech-g300.device` → `DeviceMatch=usb:046d:c246`、`Driver=logitech_g300`。https://github.com/libratbag/libratbag/blob/master/data/devices/logitech-g300.device
- 所以 G300 的資料可以直接套用在 G300s。

## 2. 協定摘要

主要來源：
- libratbag `src/driver-logitech-g300.c`（注意路徑是 `src/` 不是 `drivers/`）：https://github.com/libratbag/libratbag/blob/master/src/driver-logitech-g300.c
- ratslap `main.c`（Linux CLI，libusb，GPL-2）：https://github.com/krayon/ratslap/blob/main/main.c

### 2.1 Report 一覽

| Report ID | 方向 | 長度（含 ID） | 內容 | 來源 |
|---|---|---|---|---|
| 0xF0 | GET | 4 | 目前狀態：byte1 bit0 未知、bit1–3 = 目前 DPI 檔位、bit4–7 = 目前設定檔 | libratbag `logitech_g300_F0_report` |
| 0xF0 | SET | 4 | 切換設定檔：`F0 (0x80 \| idx<<4) 00 00`，即 `F0 80/90/A0 00 00` | libratbag `set_active_profile`；ratslap `change_mode`（usbmon 抓到 `f0800000` 等） |
| 0xF0 | SET | 4 | 切換目前 DPI 檔位（不寫入記憶體）：`F0 (0x40 \| idx<<1) 00 00` | libratbag `set_current_resolution` |
| 0xF1 | SET | 2 | `F1 00`：ratslap 註解「Causes lights to turn off」，用途不明 | ratslap `mouse_editmode` |
| 0xF2 | SET | 2 | `F2 4F`：用途不明 | ratslap `mouse_editmode` |
| 0xF3/F4/F5 | GET/SET | 35 | 設定檔 1/2/3（ratslap 稱 F3/F4/F5 模式）整包讀寫 | 兩者皆同 |
| 0x80 | Input | 5 | 廠商輸入報告，用途不明 | 本機 descriptor |

注意：讀 0xF0 時 bit4–7 是否含 0x80 那個 bit（也就是讀回 0x8/0x9/0xA 還是 0/1/2），libratbag 直接拿來比 index，沒有遮罩；實作時要先讀一次看實際值再決定。

### 2.2 設定檔 Feature report（35 bytes）

| Offset | 欄位 | 編碼 |
|---|---|---|
| 0 | Report ID | 0xF3 / 0xF4 / 0xF5 |
| 1 | LED 顏色 | bit0=紅、bit1=綠、bit2=藍（每色 1 bit，共 8 色：0 黑/關、1 紅、2 綠、3 黃、4 藍、5 洋紅、6 青、7 白）；bit3–7 未知，寫入時保留原值 |
| 2 | 回報率 | 0=1000 Hz、1=125、2=250、3=500 |
| 3–6 | DPI 檔位 1–4 | bit7=是否為預設檔位（四個裡只能一個）；低位 = DPI/250（1–10 → 250–2500）。libratbag 視為 7 bits；ratslap 只取低 4 bits 且把 0 當 4000，並在設預設時 `&= 0x3F`（暗示 bit6 也有意義）。安全做法：只改 bit7 與低 4 bits，其餘保留 |
| 7 | DPI Shift | ratslap：低 4 bits = shift 時的 DPI/250，bit6(0x40)=停用；libratbag 標為 unknown |
| 8–34 | 9 顆按鍵 × 3 bytes | 順序：左鍵、右鍵、中鍵、G4、G5、G6、G7、G8、G9 |

每顆按鍵 3 bytes：`[code, modifier, key]`

- `code`（只用低 4 bits，ratslap 以 `& 0x0F` 解讀）：

| code | 動作 | ratslap 名稱（X11 編號） | libratbag 動作 |
|---|---|---|---|
| 0x00 | 不是滑鼠鍵：看 modifier/key；三個都 0 = **停用** | NONE | 鍵盤鍵或 none |
| 0x01 | 滑鼠鍵 1（左） | Button1 | BUTTON(1) |
| 0x02 | 滑鼠鍵 2（右） | Button2 | BUTTON(2) |
| 0x03 | 滑鼠鍵 3（中） | Button3 | BUTTON(3) |
| 0x04 | 滑鼠鍵 4（上一頁／back） | Button6 | BUTTON(4) |
| 0x05 | 滑鼠鍵 5（下一頁／forward） | Button7 | BUTTON(5) |
| 0x06–0x09 | 滑鼠鍵 6–9 | Button8–11 | BUTTON(6–9) |
| 0x0A | DPI 上調 | DPIUp | RESOLUTION_UP |
| 0x0B | DPI 下調 | DPIDown | RESOLUTION_DOWN |
| 0x0C | DPI 循環 | DPICycle | RESOLUTION_CYCLE_UP |
| 0x0D | 切換設定檔 | ModeSwitch | PROFILE_CYCLE_UP |
| 0x0E | DPI Shift（按住暫時切換） | DPIShift | RESOLUTION_ALTERNATE |
| 0x0F | 回到預設 DPI | DPIDefault | RESOLUTION_DEFAULT |

  （ratslap 用 X11 編號，因為 X11 的 4/5 是滾輪，所以 HID 的第 4 顆在它那裡叫 Button6。）
- `modifier`：bitmap，0x01 LCtrl、0x02 LShift、0x04 LAlt、0x08 LGUI（⌘）、0x10 RCtrl、0x20 RShift、0x40 RAlt、0x80 RGUI（與標準 HID 鍵盤 modifier byte 相同）。
- `key`：USB HID Keyboard usage（Usage Page 0x07，例如 0x04='a'、0x2B=Tab、0x50=←）。只能**一個**一般鍵＋任意 modifier；不支援巨集序列。
- ratslap 實測：滑鼠鍵也可以加 modifier（例如 code=0x02、modifier=0x01 → Ctrl+右鍵）；左右鍵也能改。
- 滾輪上下不能重新指定。

範例（ratslap 註解中的 F5 原始資料）：

```
F5 04 03 | 02 84 06 08 | 44 | 01 00 00 | 02 00 00 | 03 00 00 | 04 00 00 | 05 00 00 | 06 00 00 | 07 00 00 | 08 00 00 | 09 00 00
ID 藍 500Hz  500 *1000 1500 2000  shift停用  左      右       中       G4→4     G5→5     G6→6     G7→7     G8→8     G9→9
```

### 2.3 讀寫流程

- **讀**：對 0xF3、0xF4、0xF5 各做一次 GET_REPORT(Feature)，長度 35；再讀 0xF0 取得目前設定檔與 DPI 檔位。
- **寫**：改好整包 35 bytes 後 SET_REPORT(Feature)。libratbag 直接寫；ratslap 寫前會先送一串「進入編輯模式」的指令（usbmon 從 Windows 軟體抓到的）：
  `F0 42 39 00` → `F2 4F` → `F0 00 00 00` → `F1 00` →（等 0.5 秒）→ `F0 42 00 00`，然後才讀、改、寫。
  兩種作法都有人用；建議**先照 libratbag 不送編輯序列**，寫完讀回比對，不一致再改用 ratslap 序列。
- 寫入很慢：ratslap 每次 SET 後 `usleep(500000)`，再讀回 `memcmp` 驗證。照做。
- 切設定檔：`F0 80/90/A0 00 00`。

## 3. G300s 預設按鍵（實體位置）

實體位置（ViToni/g300s-setup 的示意圖 `doc/g300s-schematics.png`，https://github.com/ViToni/g300s-setup ）：

- 1 = 左鍵、2 = 右鍵、3 = 滾輪按下
- **G4、G5**：左鍵外側邊緣，G5 在前（靠近線）、G4 在後
- **G6、G7**：右鍵外側邊緣，G7 在前、G6 在後
- **G9、G8**：滾輪後方中線，G9 在前、G8 在後

出廠預設（Logitech G300 使用手冊第 7 頁「Features」，https://www.manualsdir.com/manuals/162849/logitech-gaming-g300.html?page=7 ；Logitech 官方快速入門 PDF https://www.logitech.com/assets/47559/5/gaming-mouse-g300-quick-start-guide.pdf 的表格一致）：

| 項目 | 設定檔 1（MMO） | 設定檔 2（FPS） | 設定檔 3（Productivity） |
|---|---|---|---|
| 指示燈 | 紅 | 綠 | 藍 |
| DPI | 500/1000/1500/2500 | 500/1000/1500/2500 | — |
| 預設 DPI | 1000 | 1000 | 1000 |
| DPI Shift | — | 500 | — |
| 回報率 | 500 | 1000 | 500 |
| G4 | 上一頁（滑鼠鍵 4） | 上一頁 | 上一頁 |
| G5 | 下一頁（滑鼠鍵 5） | 下一頁 | 下一頁 |
| G6 | Ctrl | DPI 下 | Ctrl-C |
| G7 | Alt | DPI 上 | Ctrl-V |
| G8 | 切換設定檔 | 切換設定檔 | 切換設定檔 |
| G9 | DPI 循環 | DPI Shift | Ctrl-X |

注意：預設的 Ctrl-C/V/X 是 **Ctrl** 不是 ⌘，所以在 Mac 上 G6/G7/G9 幾乎沒用，這正是要自己設定的原因。實際值以讀出來的為準（之前用 LGS 改過的話會不同；ratslap README 範例中 F3 是青色、G6/G7 = LCtrl/LAlt）。

## 4. macOS 可行性

結論：**可行，不需要 kext 或 DriverKit entitlement**。Feature report 走 USB control endpoint，user space 透過 IOKit `IOHIDDeviceGetReport/SetReport` 就能做。

要注意的點：

1. **設定用的 report 在「鍵盤」介面（usage 1/6）上**。macOS 10.15 起，user space 開啟被系統視為鍵盤／滑鼠的 HID 裝置（`IOHIDDeviceOpen`）需要「輸入監控（Input Monitoring）」權限，否則回 `kIOReturnNotPermitted (0xE00002E2)`。
   - hidapi 討論 #489（`hid_open_path` 回 e00002e2）：https://github.com/libusb/hidapi/discussions/489
   - Wine bug 50153（Catalina 之後沒有 Input Monitoring 就打不開 HID）：https://list.winehq.org/pipermail/wine-bugs/2020-November/544963.html
   - Apple DTS：系統只限制它認得的鍵盤／滑鼠類型：https://developer.apple.com/forums/thread/804793
   - 可用 `IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)` 觸發權限詢問；命令列工具常常不會跳詢問，要手動到「系統設定 → 隱私權與安全性 → 輸入監控」加入 Terminal（或打包成有 bundle ID 的 App）：https://developer.apple.com/forums/thread/128641
   - 這點要實測：有人回報 SetReport 在沒有 open 的情況下仍可成功，但不保證。
2. **hidapi 在 macOS 預設是獨佔開啟（seize）**：`hid_init()` 會呼叫 `hid_darwin_set_open_exclusive(1)`，用 `kIOHIDOptionsTypeSeizeDevice` 開啟（hidapi `mac/hid.c`：https://github.com/libusb/hidapi/blob/master/mac/hid.c ，`hid_init` 與 `hid_darwin_set_open_exclusive`）。對鍵盤介面 seize 可能要 root，也會在開啟期間讓系統收不到這個介面的事件。**務必在 `hid_init()` 後呼叫 `hid_darwin_set_open_exclusive(0)`**，或自己用 IOKit 以 `kIOHIDOptionsTypeNone` 開啟。
   - Python 的 `hidapi`（cython-hidapi）套件不一定有包這個函式；用 ctypes 直接呼叫 libhidapi，或乾脆寫 Swift。
3. hidapi 的 `hid_send_feature_report` 第一個 byte 是 Report ID（0xF3），macOS 後端會把它拆成 `reportID` 參數、其餘 34 bytes 當資料（見 `set_report`）；`hid_get_feature_report` 同理，buffer 給 35。
4. App Sandbox 下 IOKit feature report 會失敗，工具不要開 sandbox（自用即可）。
5. **與 Karabiner-Elements 衝突**：Karabiner 若對這隻滑鼠開了「Modify events」，它會 seize 裝置，我們的工具可能開不了（`kIOReturnExclusiveAccess`）。寫入設定時先在 Karabiner 關掉這隻裝置。
6. 寫入的是滑鼠內建記憶體，設好後換電腦、拔插都有效，不需常駐程式。

## 5. 替代方案：Karabiner-Elements（軟體層）

- 支援 `from.pointing_button`（`button1`…`button32`）→ `to.key_code`＋modifiers，可用 `device_if` 限定 `vendor_id: 1133, product_id: 49734`。文件：https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/from/ ；社群範例：https://gist.github.com/SavvyGuard/b1123fe4d4f9c0de701547a44b16a821
- 滑鼠預設不處理，要在 Karabiner 的 Devices 分頁手動勾選這隻滑鼠。
- 優點：不碰韌體、可做任意巨集、可依 App 切換。缺點：要常駐、要 Input Monitoring 與 Driver Extension 權限、只在裝了 Karabiner 的 Mac 有效。
- 最佳組合：用自製工具把 G4–G9 寫成「純滑鼠鍵 4–9」（或直接寫成需要的 ⌘ 快捷鍵），需要複雜功能時再交給 Karabiner。

## 6. 建議實作計畫

1. **語言**：Swift 命令列工具（直接用 IOKit `IOHIDManager`，免裝 hidapi、可內嵌 Info.plist 拿 bundle ID 方便授權）。替代：Python + ctypes 呼叫 Homebrew `hidapi`，記得關 exclusive。
2. **找裝置**：比對 VID 0x046D、PID 0xC246、`PrimaryUsagePage=1 / PrimaryUsage=6`（或 `MaxFeatureReportSize=35`）的那個 IOHIDDevice。
3. **第一階段（唯讀）**：`IOHIDDeviceOpen(kIOHIDOptionsTypeNone)` → GET 0xF0、0xF3–F5 → 解碼印出 → 把原始 35 bytes 存成備份檔（JSON＋hex）。先確認權限、讀值、F0 編碼。
4. **第二階段（寫入）**：設定檔用 JSON/YAML 描述（顏色、回報率、DPI×4、預設檔位、shift、9 顆鍵）；以讀到的原始資料為底只改目標欄位（保留未知 bit）→ SET → 等 0.5 秒 → GET 比對。先拿最不常用的設定檔（例如 F5）試，並保留「還原備份」指令。
5. **第三階段**：切換設定檔、Karabiner 範本、需要的話加簡單 GUI（SwiftUI 選單列）。

## 7. 風險

- 寫錯可能讓左鍵／切換設定檔被設成停用：工具要強制至少一個設定檔保留左鍵，寫前先存備份；ratslap 社群使用多年未見變磚回報，且可整包寫回原值。
- 位元意義有幾處不確定（LED byte 高位、DPI byte bit6、0xF0 讀回格式、byte 7）：一律「讀－改－寫」保留未知 bit。
- 需要輸入監控權限；CLI 可能不會跳詢問，要手動加。
- 與 Karabiner 同時抓裝置會衝突。
- 寫入慢，連續寫三個設定檔中間要等。
- 授權：libratbag 是 MIT，ratslap 是 GPL-2；參考協定自己重寫沒問題，不要直接複製 ratslap 程式碼。

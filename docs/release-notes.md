Configure the Logitech G300 / G300s on macOS without Logitech software. Settings are written to the mouse's onboard memory. 在 macOS 上設定羅技 G300／G300s，不需要羅技軟體。

**v1.1.0**: English + 繁體中文 interface (follows your system language). 介面支援英文與繁體中文，跟著系統語言切換。

---

在 macOS 上設定 Logitech G300 / G300s 滑鼠按鍵，不需要 Logitech 軟體。設定直接寫進滑鼠的內建記憶體，之後換電腦、拔插都有效，不用常駐程式。

## 下載與安裝
1. 下載 `G300s-Config-*.zip`，解壓縮後把「G300s Config」拖進「應用程式」。
2. 第一次打開時，到「系統設定 → 隱私權與安全性 → 輸入監控」，把「G300s Config」打開，再重開 App。
   G300s 的設定介面和滑鼠的鍵盤介面在同一個 USB 裝置上，所以需要這個權限。App 不會記錄你的鍵盤或滑鼠輸入。

## 功能
- 讀取三組設定檔：LED、回報率、DPI、9 顆按鍵
- 每顆按鍵可設成左鍵、右鍵、中鍵、上一頁／下一頁、滑鼠鍵 6–9、DPI 調整、切換設定檔、停用，或一組鍵盤快捷鍵（例如 ⌘C）
- 寫入前自動備份到 `~/.g300s-backups`，寫入後讀回比對；可以匯出備份，也能從備份還原
- 防呆：每組設定檔至少要留一顆左鍵，避免改完沒辦法點

需要 macOS 13 以上，Apple Silicon 和 Intel 都支援。另附命令列工具 `g300s`，用法見 README。

本專案與 Logitech 無關，是非官方工具。寫入滑鼠有風險，使用前請先備份。

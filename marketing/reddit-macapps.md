# r/macapps 貼文草稿

- 發文前：先看 r/macapps 側欄與置頂的最新規則（開發者自介、flair、發文頻率、是否限定星期幾）。用 developer／self-promotion 類的 flair。
- 建議先把 App 介面做英文化再發；目前介面只有繁體中文，英文圈留言多半會先問這個。
- 附圖：docs/screenshot.png（最好換成英文介面的截圖）。
- 發文後留在串裡回問題，至少前幾個小時。

---

**Title:** I made a free, open-source Mac app to remap the Logitech G300 / G300s (Logitech's own software no longer works on modern macOS)

**Body:**

I still use a Logitech G300s: light, cheap, and 9 buttons. The only official way to configure it was Logitech Gaming Software, which never got a native Apple Silicon build, Logitech has pulled the downloads, and G HUB doesn't list this mouse as supported. So I wrote my own tool.

**G300s Config** is a small native SwiftUI app (plus a CLI) that writes button mappings straight into the mouse's onboard memory:

- Remap all 9 buttons: left/right/middle, back/forward, buttons 6–9, DPI controls, profile switch, disable, or a keyboard shortcut like ⌘C / ⌘⇧Tab
- 3 onboard profiles; settings live on the mouse, so nothing runs in the background and it works on any computer you plug it into
- Automatic backup before every write, read-back verification, and it refuses to save a profile with no left click
- macOS 13+, universal (Apple Silicon + Intel), Developer ID signed and notarized
- Free, MIT licensed, no network access, no telemetry

It needs Input Monitoring permission, because the mouse exposes its config channel on the same USB interface as its built-in "keyboard". The app doesn't read or log your input; the source is there to check.

Caveats, to be upfront: the UI is currently in Traditional Chinese only (the README has English instructions with the Chinese labels next to each step). LED / DPI / report rate are shown but not editable yet. Only the G300 and G300s are supported.

GitHub: https://github.com/khmer-chi/g300s-mouse-tool
Download: https://github.com/khmer-chi/g300s-mouse-tool/releases/latest

I'm the developer. Not affiliated with Logitech. Bug reports and feedback welcome.

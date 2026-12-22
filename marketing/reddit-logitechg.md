# r/LogitechG 貼文草稿

- r/LogitechG 是 Logitech G 的社群（有官方人員出沒）。發文前先看規則有沒有禁止第三方軟體／自我宣傳；不確定就先發訊息問 mod。
- 語氣：幫 G300s 老用戶解決問題，不要批評 Logitech。
- 規則不允許的話，改用 thread-replies.md 回覆既有的提問串即可。

---

**Title:** G300 / G300s owners on Mac: I wrote a free open-source tool to remap the buttons (onboard memory, works on Apple Silicon)

**Body:**

If you still have a G300 or G300s and moved to a newer Mac, you've probably noticed there's no working way to configure it: LGS for Mac isn't available anymore and doesn't run natively on Apple Silicon, and G HUB doesn't support this mouse.

I made a small Mac app + command-line tool that writes directly to the mouse's onboard memory, the same memory LGS used to write:

- All 9 buttons, 3 profiles. Actions: mouse buttons, back/forward, DPI up/down/cycle/shift, profile cycle, disable, or a keyboard shortcut (e.g. ⌘C / ⌘V instead of Ctrl+C / Ctrl+V)
- Since it's stored on the mouse, the mapping also works on Windows/Linux machines afterwards, and nothing needs to stay running
- Backs up the current profiles before writing and verifies after
- macOS 13+, Apple Silicon and Intel, notarized, MIT licensed, no telemetry

Limitations: LED/DPI values are read-only so far. The UI is in English and Traditional Chinese (follows your macOS language).

https://github.com/khmer-chi/g300s-mouse-tool

Disclosure: I'm the author, it's a hobby project and not affiliated with Logitech. Happy to answer questions.

# Show HN 草稿

- 規則重點：Show HN 要是能實際試用的東西（這個符合）；標題不要行銷用語、不要全大寫或驚嘆號；不要請朋友灌票或留言。
- 發文時間：美國平日上午（台灣晚上 9 點到半夜）。
- 發完由作者在留言區補一則說明（下面的 text 可以當第一則留言或貼文內文）。

---

**Title:** Show HN: Configure the Logitech G300s on macOS by writing its onboard memory

**URL:** https://github.com/khmer-chi/g300s-mouse-tool

**Text:**

The Logitech G300s is a cheap 9-button mouse that a lot of people still use. Its only configuration tool, Logitech Gaming Software, has no native Apple Silicon build and the downloads have been pulled, and G HUB doesn't support the mouse. The good news is the mouse stores its button mappings in onboard memory, so you only need a way to write it once.

This is a SwiftUI app and a CLI that do that over IOKit (IOHIDManager). No kext, no hidapi, no sudo. The protocol is small: three profiles, each a 35-byte HID feature report (0xF3–0xF5) that you read, patch and write back, documented in libratbag's G300 driver, which I used as the reference.

A few things I ran into:

- The config reports live on the mouse's keyboard interface, so macOS requires Input Monitoring permission even though the tool never reads input events.
- Opening the device without exclusive access keeps the mouse usable while you edit.
- Every write is preceded by a JSON backup and followed by a read-back comparison, and a profile with no left-click button is rejected so you can't brick your clicking.
- Unknown bits in the LED/DPI bytes are preserved as-is.

It's MIT licensed, notarized, universal. The UI and CLI are in English and Traditional Chinese, following the system language. Feedback welcome, especially from anyone with a G300 (non-s) to confirm it behaves the same.

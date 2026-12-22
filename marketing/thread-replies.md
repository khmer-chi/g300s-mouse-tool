# 既有討論串的回覆範本

原則：先回答對方的問題（官方軟體現況、替代方案），工具放第二；標明自己是作者；每個串只回一次，不要複製貼上到一堆串裡，照該社群規則調整（有些地方不准貼連結或自我推廣）。舊串（幾年前、已封存）不要挖。

## 英文：「G300s 在 Mac 上要怎麼設定按鍵？」

> Logitech Gaming Software was the only official tool for the G300/G300s. It doesn't run natively on Apple Silicon, Logitech has pulled the downloads, and G HUB doesn't list this mouse as supported. The good part is the G300s stores its mappings in onboard memory, so you only need to write them once from any machine and they stick (even on a Mac with no software installed).
>
> Options: configure it once on a Windows PC with LGS if you still have an installer, or use an open-source tool. On macOS I wrote one for exactly this: https://github.com/khmer-chi/g300s-mouse-tool (free, MIT, notarized, Apple Silicon + Intel; it needs Input Monitoring permission; the UI is Chinese for now but the README is in English). Disclosure: I'm the author. On Linux, ratslap or libratbag/Piper do the same.

## 英文：「側鍵在 Mac 上送出 Ctrl+C／不能用」

> That's the mouse's onboard profile: some of the G-buttons are mapped to keyboard shortcuts like Ctrl+C/V/X, which do nothing useful on a Mac. You can remap them in the onboard memory to ⌘C/⌘V or to mouse buttons 4–9 (and then use those in other apps or Karabiner). I made a small open-source Mac tool that does this without Logitech software: https://github.com/khmer-chi/g300s-mouse-tool (I'm the author; free, MIT).

## 英文：一般「Mac 滑鼠改鍵軟體推薦」串（不限 G300s）

> If it's a Logitech G300/G300s specifically: tools like SteerMouse / Mac Mouse Fix remap buttons in software, which works but needs an app running. The G300s can also store mappings on the mouse itself; I wrote a free tool for that: https://github.com/khmer-chi/g300s-mouse-tool (author here). For other mice, SteerMouse and Mac Mouse Fix are the usual answers.

## 中文：PTT／Mobile01「G300s 原廠軟體不支援，Mac 怎麼改鍵」

> G300s 的原廠軟體 LGS 在新 Mac 上確實不能用了（沒有 Apple Silicon 原生版，官網下載也撤了），G HUB 也不支援這隻。
> 不過 G300s 的按鍵設定是存在滑鼠的內建記憶體裡，只要找個工具寫一次就好，之後插哪台電腦都有效，不用常駐軟體。
> 如果只想在軟體層改鍵，Mac Mouse Fix、SteerMouse 也可以，但要一直開著。
> 我自己寫了一個免費開源的 Mac 工具專門做這件事，有需要可以試試：https://github.com/khmer-chi/g300s-mouse-tool
> （我是作者，跟羅技無關。）

## 中文：Threads／臉書上有人抱怨 G300s 在 Mac 不能設定

> 我也是遇到這個問題才自己寫了一個 😂 G300s 的設定可以直接寫進滑鼠，寫完不用裝任何軟體：github.com/khmer-chi/g300s-mouse-tool（免費開源，我是作者）

// Every user-facing string of the app, CLI and device layer: key -> (English, 繁體中文).
// Placeholders are printf style and must match between the two languages
// (checked by LocalizationTests).

extension L10n {
    public static let table: [String: (en: String, zh: String)] = [
        // MARK: Common
        "app.name": ("G300s Config", "G300s 設定"),
        "list.separator": (", ", "、"),
        "common.cancel": ("Cancel", "取消"),
        "common.unknown": ("Unknown", "未知"),
        "profile.name": ("Profile %d", "設定檔 %d"),

        // MARK: Button actions (picker and descriptions)
        "action.left": ("Left Click", "左鍵"),
        "action.right": ("Right Click", "右鍵"),
        "action.middle": ("Middle Click", "中鍵"),
        "action.back": ("Back (Button 4)", "上一頁（滑鼠鍵 4）"),
        "action.forward": ("Forward (Button 5)", "下一頁（滑鼠鍵 5）"),
        "action.button": ("Button %d", "滑鼠鍵 %d"),
        "action.dpiUp": ("DPI Up", "DPI 上調"),
        "action.dpiDown": ("DPI Down", "DPI 下調"),
        "action.dpiCycle": ("DPI Cycle", "DPI 循環"),
        "action.dpiShift": ("DPI Shift (Hold)", "DPI Shift（按住）"),
        "action.dpiDefault": ("Default DPI", "回到預設 DPI"),
        "action.profileCycle": ("Cycle Profiles", "切換設定檔"),
        "action.keyboard": ("Keyboard Shortcut…", "鍵盤快捷鍵…"),
        "action.keyboardCombo": ("Keyboard %@", "鍵盤 %@"),
        "action.disabled": ("Disabled", "停用"),
        "action.unknownHighBits": (" [unknown code high bits 0x%02x]", " [code 高位 0x%02x 未知]"),

        // MARK: Physical buttons
        "button.left": ("Left Button", "左鍵"),
        "button.right": ("Right Button", "右鍵"),
        "button.middle": ("Middle Button", "中鍵"),
        "button.left.short": ("L", "左"),
        "button.right.short": ("R", "右"),
        "button.middle.short": ("M", "中"),
        "location.left": ("Main left button", "主按鍵左邊"),
        "location.right": ("Main right button", "主按鍵右邊"),
        "location.middle": ("Press the scroll wheel", "按下滾輪"),
        "location.G4": ("Left side, rear (toward palm)", "左鍵外側，後面那顆（靠手掌）"),
        "location.G5": ("Left side, front (toward cable)", "左鍵外側，前面那顆（靠線）"),
        "location.G6": ("Right side, rear", "右鍵外側，後面那顆"),
        "location.G7": ("Right side, front", "右鍵外側，前面那顆"),
        "location.G8": ("Behind the wheel, rear", "滾輪後方，後面那顆"),
        "location.G9": ("Behind the wheel, front (next to wheel)", "滾輪後方，前面那顆（緊貼滾輪）"),

        // MARK: Key names that differ by language
        "key.space": ("Space", "空白鍵"),
        "key.mute": ("Mute", "靜音"),
        "key.volumeUp": ("Volume +", "音量 +"),
        "key.volumeDown": ("Volume −", "音量 −"),

        // MARK: LED colors
        "led.0": ("Off", "關閉"),
        "led.1": ("Red", "紅"),
        "led.2": ("Green", "綠"),
        "led.3": ("Yellow", "黃"),
        "led.4": ("Blue", "藍"),
        "led.5": ("Magenta", "洋紅"),
        "led.6": ("Cyan", "青"),
        "led.7": ("White", "白"),

        // MARK: App - status bar and connection states
        "status.loading": ("Loading…", "讀取中…"),
        "status.connected": ("Connected: %@", "已連線：%@"),
        "status.notFound": ("G300s Not Found", "找不到 G300s"),
        "status.noPermission": ("Input Monitoring Permission Needed", "需要「輸入監控」權限"),
        "status.exclusive": ("Mouse In Use by Another App", "滑鼠被其他程式獨佔"),
        "status.readFailed": ("Couldn’t Read the Mouse", "讀取失敗"),
        "refresh": ("Refresh", "重新整理"),
        "refresh.help": ("Read the mouse again", "重新讀取滑鼠"),
        "refresh.helpKeepEdits": ("Read the mouse again. If its settings haven’t changed, your unapplied edits are kept.",
                                  "重新讀取滑鼠；如果滑鼠內容沒變，尚未套用的修改會保留"),
        "notFound.title": ("Mouse Not Found", "找不到滑鼠"),
        "notFound.hint": ("Connect the mouse, then click Refresh.", "接上後按「重新整理」。"),
        "exclusive.text": ("This is usually Karabiner-Elements with “Modify events” turned on for this mouse. In Karabiner’s Devices tab, temporarily uncheck the G300s, then click Refresh.",
                           "常見原因是 Karabiner-Elements 對這隻滑鼠開了 Modify events。請到 Karabiner 的 Devices 分頁暫時取消勾選 G300s，再按「重新整理」。"),

        // MARK: App - permission screen
        "permission.body": ("The G300s settings channel shares a USB interface with the mouse’s keyboard functions, so macOS requires Input Monitoring permission to read or write it. This app never records your keyboard or mouse input.",
                            "G300s 的設定通道和滑鼠的鍵盤介面在同一個 USB 介面上，macOS 規定要有「輸入監控」權限才能讀寫。本 App 不會記錄你的鍵盤或滑鼠輸入。"),
        "permission.step1": ("1. Click the button below to open System Settings → Privacy & Security → Input Monitoring.",
                             "1. 按下面的按鈕打開「系統設定 → 隱私權與安全性 → 輸入監控」"),
        "permission.step2": ("2. Turn on “G300s Config” (if it isn’t listed, click “+” and add this app).",
                             "2. 把「G300s 設定」的開關打開（沒看到就按「＋」加入這個 App）"),
        "permission.step3": ("3. Come back and click Refresh. If the mouse still can’t be read, quit the app (⌘Q) and open it again.",
                             "3. 回到這裡按「重新整理」；若仍無法讀取，請結束 App（⌘Q）再重新打開"),
        "permission.openSettings": ("Open System Settings", "打開系統設定"),
        "permission.quit": ("Quit", "結束 App"),

        // MARK: App - editor
        "profile.picker": ("Profile", "設定檔"),
        "profile.activeSuffix": (" (Active)", "（使用中）"),
        "profile.noLeftClick": ("No button in this profile is set to Left Click. So the mouse can still click after writing, at least one button must be Left Click before you can apply.",
                                "這個設定檔現在沒有任何按鍵是「左鍵」。為了避免寫入後滑鼠無法點擊，必須至少留一顆按鍵設成左鍵才能套用。"),
        "summary.led": ("LED: %@", "LED：%@"),
        "summary.reportRate": ("Report rate: %@", "回報率：%@"),
        "summary.dpi": ("DPI:", "DPI："),
        "summary.dpiDefault": ("Default level", "預設檔位"),
        "summary.dpiShift": ("DPI Shift: %@", "DPI Shift：%@"),
        "summary.fromBackup": ("(From backup, not written yet)", "（備份值，尚未寫入）"),
        "summary.switch": ("Switch to This Profile", "切換到此設定檔"),
        "summary.switchHelp": ("Make the mouse use this profile now (doesn’t change its onboard memory)",
                               "讓滑鼠立即改用這個設定檔（不會改動內建記憶體）"),
        "row.changed": ("Changed (was: %@)", "已修改（原本：%@）"),
        "row.action": ("Action", "動作"),
        "row.custom": ("Other (keep as is): %@", "其他（保留原值）：%@"),
        "keyEditor.key": ("Key", "按鍵"),
        "keyEditor.modifiersOnly": ("(Modifiers only)", "（只按修飾鍵）"),
        "keyEditor.record": ("Record", "錄製"),
        "keyEditor.recording": ("Press a shortcut…", "請按下快捷鍵…"),
        "keyEditor.recordHelp": ("Click, then press a key combination", "按一下後直接在鍵盤按下組合鍵"),
        "keyEditor.recordingHelp": ("Press the key combination you want (e.g. ⌘C). Click again to cancel.",
                                    "按下想要的組合鍵（例如 ⌘C）；再按一次這個按鈕取消"),
        "diagram.accessibility": ("G300s button layout", "G300s 按鍵位置圖"),
        "diagram.help": ("%@: %@", "%@：%@"),

        // MARK: App - bottom bar
        "bottom.cannotApply": ("Can’t apply: no button in %@ is set to Left Click. Set a button to Left Click first.",
                               "無法套用：%@ 沒有任何按鍵是「左鍵」。請先把某顆按鍵設成左鍵。"),
        "bottom.export": ("Export Backup…", "匯出備份…"),
        "bottom.exportHelp": ("Save the mouse’s 3 profiles as a JSON file", "把滑鼠目前的 3 個設定檔存成 JSON"),
        "bottom.restore": ("Restore from Backup…", "從備份還原…"),
        "bottom.restoreHelp": ("Load a backup into the editor. Nothing is written until you click Apply to Mouse.",
                               "載入備份檔到編輯畫面，確認後按「套用到滑鼠」才會寫入"),
        "bottom.revert": ("Revert Changes", "還原變更"),
        "bottom.revertHelp": ("Discard changes you haven’t applied", "放棄尚未套用的修改"),
        "bottom.apply": ("Apply to Mouse", "套用到滑鼠"),

        // MARK: App - confirm dialog
        "confirm.title": ("Write to Mouse?", "寫入滑鼠？"),
        "confirm.write": ("Write", "寫入"),
        "confirm.profile": ("%@:", "%@："),
        "confirm.change": ("  %@: %@ → %@", "  %@：%@ → %@"),
        "confirm.settingsToo": ("  LED, report rate and DPI will also be set to the backup’s values",
                                "  LED／回報率／DPI 也會改成備份裡的值"),
        "confirm.backupNote": ("The current settings are backed up to ~/.g300s-backups before writing.",
                               "寫入前會先自動備份目前內容到 ~/.g300s-backups。"),

        // MARK: App - banners and panels
        "banner.writing": ("Writing…", "寫入中…"),
        "banner.changedSinceEdit": ("The mouse’s settings changed after you started editing, so nothing was written. Click Refresh and make your changes again.",
                                    "滑鼠內容在你編輯之後有變動，為了安全沒有寫入。請按「重新整理」後再設定一次。"),
        "banner.written": ("Wrote %@ and verified the read-back. Backup from before writing: %@",
                           "已寫入 %@，讀回內容一致。寫入前的備份：%@"),
        "banner.mismatchItem": ("%@ (differs at %@)", "%@（差異位置 %@）"),
        "banner.mismatch": ("Read-back after writing doesn’t match: %@. The window now shows what’s actually on the mouse. To undo, use Restore from Backup… and choose %@.",
                            "寫入後讀回不一致：%@。畫面已顯示滑鼠目前的實際內容。可用「從備份還原…」選 %@ 還原。"),
        "banner.writeFailed": ("Writing didn’t complete: %@", "沒有寫入完成：%@"),
        "banner.switched": ("Switched to %@.", "已切換到%@。"),
        "banner.switchUnconfirmed": ("Sent the switch command, but the mouse reports a different profile than %@. Check the mouse’s LED to confirm.",
                                     "已送出切換指令，但滑鼠回報的設定檔不是 %@，請看滑鼠燈號確認。"),
        "banner.switchFailed": ("Couldn’t switch profiles: %@", "切換失敗：%@"),
        "banner.exported": ("Backed up the mouse’s 3 profiles to %@", "已把滑鼠目前的 3 個設定檔備份到 %@"),
        "banner.exportFailed": ("Backup failed: %@", "備份失敗：%@"),
        "banner.backupLoaded": ("Loaded backup (%@). Changed buttons are highlighted; nothing is written until you click Apply to Mouse.",
                                "已載入備份（%@）。有變動的按鍵已標示，確認後按「套用到滑鼠」才會寫入。"),
        "banner.backupSame": ("The backup matches the mouse’s current settings. Nothing to write.",
                              "備份內容與滑鼠目前設定相同，不用寫入。"),
        "banner.backupUnreadable": ("Couldn’t read the backup file: %@", "無法讀取備份檔：%@"),
        "backup.empty": ("The backup file contains no profiles.", "備份檔裡沒有設定檔"),
        "panel.exportTitle": ("Export Backup", "匯出備份"),
        "panel.restoreTitle": ("Restore from Backup", "從備份還原"),
        "panel.restoreMessage": ("Choose a backup file. The differences are shown first; nothing is written until you click Apply to Mouse.",
                                 "選擇備份檔。載入後會先顯示差異，按「套用到滑鼠」才會寫入。"),

        // MARK: Device errors (app and CLI)
        "device.notFound": ("Logitech G300s not found (USB 046d:c246). Make sure the mouse is connected.",
                            "找不到 Logitech G300s（USB 046d:c246）。請確認滑鼠已接上。"),
        "device.noConfigInterface": ("Found a G300s, but not its configuration interface (35-byte feature report, usage 1/6 + 0xFF80).",
                                     "找到 G300s，但沒有找到含 35-byte feature report 的設定介面（usage 1/6 + 0xFF80）。"),
        "device.notPermitted": ("""
            Can’t open the mouse (IOHIDDeviceOpen returned 0xE00002E2 kIOReturnNotPermitted).
            macOS requires Input Monitoring permission to access keyboard/mouse HID devices:
              1. Open System Settings → Privacy & Security → Input Monitoring
              2. Click “+”, add the terminal app you use (Terminal, iTerm2, Ghostty, VS Code…) or the “G300s Config” app, and turn it on
              3. Quit that app completely (⌘Q), open it again, and retry
            """, """
            無法開啟滑鼠（IOHIDDeviceOpen 回傳 0xE00002E2 kIOReturnNotPermitted）。
            macOS 需要「輸入監控」權限才能存取鍵盤／滑鼠類 HID 裝置：
              1. 打開「系統設定 → 隱私權與安全性 → 輸入監控（Input Monitoring）」
              2. 按「+」加入你正在用的終端機 App（Terminal、iTerm2、Ghostty、VS Code…）或「G300s 設定」App，並把開關打開
              3. 完全結束（⌘Q）該 App 再重新打開，然後重試
            """),
        "device.exclusive": ("""
            The mouse is held exclusively by another app (0xE00002C5 kIOReturnExclusiveAccess).
            This is usually Karabiner-Elements with “Modify events” turned on for this mouse:
            in Karabiner’s Devices tab, temporarily uncheck the G300s and try again.
            """, """
            裝置被其他程式獨佔（0xE00002C5 kIOReturnExclusiveAccess）。
            常見原因是 Karabiner-Elements 對這隻滑鼠開了 Modify events：
            請到 Karabiner 的 Devices 分頁暫時取消勾選 G300s 後再試。
            """),
        "device.ioFailed": ("%@ failed: IOReturn 0x%08x", "%@ 失敗：IOReturn 0x%08x"),

        // MARK: CLI
        "cli.usage": ("""
            g300s — configure the Logitech G300s onboard memory

            Usage:
              g300s read [--json]                      Read the 3 profiles and current status (read-only)
              g300s backup <file>                      Save the 3 profiles' raw bytes as JSON
              g300s set --profile N --button B --action A [--button B --action A ...] [--dry-run]
                                                       Change only the given buttons' 3 bytes (auto backup first)
              g300s restore <file> [--profile N] [--dry-run]
                                                       Write a backup back to the mouse (verified by reading back)
              g300s switch-profile N                   Switch the active profile (1–3)
              g300s actions                            List available actions and key names

            Button B: left right middle G4 G5 G6 G7 G8 G9
            Action A: left right middle back forward button4..button9
                      dpi-up dpi-down dpi-cycle profile-cycle dpi-shift dpi-default disabled
                      key:<combo>  e.g. key:cmd+c  key:cmd+shift+tab  key:f5  key:ctrl
            """, """
            g300s — Logitech G300s 內建記憶體設定工具

            用法：
              g300s read [--json]                      讀取 3 個設定檔與目前狀態（唯讀）
              g300s backup <file>                      把 3 個設定檔的原始 bytes 存成 JSON
              g300s set --profile N --button B --action A [--button B --action A ...] [--dry-run]
                                                       只改指定按鍵的 3 bytes（寫入前自動備份）
              g300s restore <file> [--profile N] [--dry-run]
                                                       把備份寫回滑鼠（寫入後讀回驗證）
              g300s switch-profile N                   切換目前設定檔（1–3）
              g300s actions                            列出可用動作與按鍵名稱

            按鍵 B：left right middle G4 G5 G6 G7 G8 G9
            動作 A：left right middle back forward button4..button9
                   dpi-up dpi-down dpi-cycle profile-cycle dpi-shift dpi-default disabled
                   key:<組合鍵>  例如 key:cmd+c  key:cmd+shift+tab  key:f5  key:ctrl
            """),
        "cli.activeMarker": ("  ← active", "  ← 目前使用中"),
        "cli.profileHeader": ("Profile %d (report 0x%02X)%@", "設定檔 %d（report 0x%02X）%@"),
        "cli.led": ("  LED color: %@", "  LED 顏色：%@"),
        "cli.ledUnknownBits": (" (unknown high bits 0x%02x)", "（未知高位 0x%02x）"),
        "cli.reportRate": ("  Report rate: %@", "  回報率：%@"),
        "cli.reportRateUnknown": ("unknown (0x%02x)", "未知 (0x%02x)"),
        "cli.dpiLevels": ("  DPI levels: %@   (* = default)", "  DPI 檔位：%@   （* = 預設）"),
        "cli.dpiShift": ("  DPI Shift: %@  (raw 0x%02x)", "  DPI Shift：%@  (raw 0x%02x)"),
        "cli.buttons": ("  Buttons:", "  按鍵："),
        "cli.raw": ("  Raw: %@", "  原始：%@"),
        "cli.status": ("F0 status: %@", "F0 狀態：%@"),
        "cli.statusDetail": ("  → profile %d, DPI level %d (byte1 high nibble = 0x%x)",
                             "  → 目前設定檔 %d、DPI 檔位 %d（byte1 高 4 bits = 0x%x）"),
        "cli.diffHeader": ("Profile %d: %d byte(s) will change", "設定檔 %d：%d 個 byte 會改變"),
        "cli.diffOld": ("  Old: %@", "  舊：%@"),
        "cli.diffNew": ("  New: %@", "  新：%@"),
        "cli.writing": ("Writing profile %d…", "寫入設定檔 %d…"),
        "cli.verified": ("  ✓ Read-back matches", "  ✓ 讀回一致"),
        "cli.mismatch": ("  ✗ Read-back mismatch! Differs at: %@", "  ✗ 讀回不一致！差異位置：%@"),
        "cli.expected": ("    Expected: %@", "    預期：%@"),
        "cli.readBack": ("    Read back: %@", "    讀回：%@"),
        "cli.needsValue": ("--%@ needs a value", "--%@ 需要一個值"),
        "cli.badProfile": ("Profile number must be 1, 2 or 3", "設定檔編號必須是 1、2 或 3"),
        "cli.device": ("Device: %@ (046d:c246)", "裝置：%@（046d:c246）"),
        "cli.backupUsage": ("Usage: g300s backup <file>", "用法：g300s backup <file>"),
        "cli.backedUp": ("Backed up 3 profiles to %@", "已備份 3 個設定檔到 %@"),
        "cli.setPairs": ("--button and --action must come in pairs (e.g. --button G4 --action left)",
                         "需要成對的 --button 與 --action（例如 --button G4 --action left）"),
        "cli.unknownButton": ("Unknown button '%@'. Valid: left right middle G4 G5 G6 G7 G8 G9",
                              "不認得的按鍵 '%@'，可用：left right middle G4 G5 G6 G7 G8 G9"),
        "cli.alreadySet": ("Profile %d already has these settings; nothing to write.", "設定檔 %d 已經是這個設定，不用寫入。"),
        "cli.dryRun": ("(--dry-run: nothing was written to the mouse)", "（--dry-run：沒有寫入滑鼠）"),
        "cli.autoBackup": ("Backed up the current settings to %@", "已自動備份目前設定到 %@"),
        "cli.mismatchRestore": ("Read-back after writing doesn't match. Run g300s restore %@ to undo.",
                                "寫入後讀回不一致。可用 g300s restore %@ 還原。"),
        "cli.restoreUsage": ("Usage: g300s restore <file> [--profile N] [--dry-run]",
                             "用法：g300s restore <file> [--profile N] [--dry-run]"),
        "cli.backupMissingProfile": ("The backup has no profile %d", "備份檔裡沒有設定檔 %d"),
        "cli.backupFile": ("Backup file: %@ (created %@)", "備份檔：%@（建立於 %@）"),
        "cli.backupSame": ("The mouse already matches the backup; nothing to write.", "滑鼠目前內容已與備份相同，不用寫入。"),
        "cli.mismatchShort": ("Read-back after writing doesn't match.", "寫入後讀回不一致。"),
        "cli.switchMismatch": ("After switching, F0 reports a profile other than %d. Check the mouse's LED to confirm.",
                               "切換後 F0 顯示的設定檔不是 %d，請以滑鼠燈號確認。"),
        "cli.switched": ("Switched to profile %d", "已切換到設定檔 %d"),
        "cli.modifiers": ("Modifiers: ctrl shift alt/opt cmd; right-hand versions rctrl rshift ralt rcmd",
                          "修飾鍵：ctrl shift alt/opt cmd，右側版本 rctrl rshift ralt rcmd"),
        "cli.keys": ("Keys: %@", "一般鍵：%@"),
        "cli.hexUsage": ("You can also give a HID usage directly as 0xNN.", "也可用 0xNN 直接指定 HID usage。"),
        "cli.unknownCommand": ("Unknown command '%@'\n", "不認得的指令 '%@'\n"),
        "cli.error": ("Error: %@", "錯誤：%@"),
    ]
}

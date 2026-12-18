// UI-level view of button actions: picker choices, display names, locations.

import G300sCore

enum ActionKind: Hashable {
    case simple(UInt8)   // mouse / DPI / profile action code 0x01...0x0F
    case keyboard        // code 0, modifier and/or key
    case disabled        // 00 00 00
    case custom          // anything else (e.g. Ctrl + right click): kept as is

    init(_ b: ButtonBinding) {
        let c = b.code & 0x0F
        if c == 0 {
            self = (b.modifier == 0 && b.key == 0) ? .disabled : .keyboard
        } else if b.modifier == 0 && b.key == 0 {
            self = .simple(c)
        } else {
            self = .custom
        }
    }

    /// Binding to store when the user picks this kind. `current` is kept for
    /// keyboard (already keyboard) and custom (original value).
    func binding(current: ButtonBinding, original: ButtonBinding) -> ButtonBinding {
        switch self {
        case .simple(let c): return ButtonBinding(code: c, modifier: 0, key: 0)
        case .disabled: return ButtonBinding(code: 0, modifier: 0, key: 0)
        case .keyboard:
            if ActionKind(current) == .keyboard { return current }
            if ActionKind(original) == .keyboard { return original }
            return ButtonBinding(code: 0, modifier: 0x08, key: 0) // ⌘ only; user picks key next
        case .custom: return original
        }
    }

    static let groups: [[(ActionKind, String)]] = [
        [(.simple(1), "左鍵"), (.simple(2), "右鍵"), (.simple(3), "中鍵")],
        [(.simple(4), "上一頁（滑鼠鍵 4）"), (.simple(5), "下一頁（滑鼠鍵 5）"),
         (.simple(6), "滑鼠鍵 6"), (.simple(7), "滑鼠鍵 7"), (.simple(8), "滑鼠鍵 8"), (.simple(9), "滑鼠鍵 9")],
        [(.simple(0x0A), "DPI 上調"), (.simple(0x0B), "DPI 下調"), (.simple(0x0C), "DPI 循環"),
         (.simple(0x0E), "DPI Shift（按住）"), (.simple(0x0F), "回到預設 DPI")],
        [(.simple(0x0D), "切換設定檔")],
        [(.keyboard, "鍵盤快捷鍵…"), (.disabled, "停用")],
    ]
}

enum ButtonInfo {
    static let titles = ["左鍵", "右鍵", "中鍵", "G4", "G5", "G6", "G7", "G8", "G9"]
    static let shortTitles = ["左", "右", "中", "G4", "G5", "G6", "G7", "G8", "G9"]
    static let locations = [
        "主按鍵左邊",
        "主按鍵右邊",
        "按下滾輪",
        "左鍵外側，後面那顆（靠手掌）",
        "左鍵外側，前面那顆（靠線）",
        "右鍵外側，後面那顆",
        "右鍵外側，前面那顆",
        "滾輪後方，後面那顆",
        "滾輪後方，前面那顆（緊貼滾輪）",
    ]
}

enum Modifiers {
    /// (symbol, left bit, right bit, name)
    static let all: [(symbol: String, left: UInt8, right: UInt8, name: String)] = [
        ("⌃", 0x01, 0x10, "Control"),
        ("⌥", 0x04, 0x40, "Option"),
        ("⇧", 0x02, 0x20, "Shift"),
        ("⌘", 0x08, 0x80, "Command"),
    ]

    static func symbols(_ m: UInt8) -> String {
        all.filter { m & ($0.left | $0.right) != 0 }.map { $0.symbol }.joined()
    }
}

enum KeyNames {
    static let special: [String: String] = [
        "enter": "Return ↩", "esc": "Esc", "backspace": "Delete ⌫", "delete": "Forward Delete ⌦",
        "tab": "Tab ⇥", "space": "空白鍵", "left": "←", "right": "→", "up": "↑", "down": "↓",
        "home": "Home", "end": "End", "pageup": "Page Up", "pagedown": "Page Down",
        "minus": "-", "equal": "=", "lbracket": "[", "rbracket": "]", "backslash": "\\",
        "semicolon": ";", "quote": "'", "grave": "`", "comma": ",", "period": ".", "slash": "/",
        "capslock": "Caps Lock", "printscreen": "Print Screen", "scrolllock": "Scroll Lock",
        "pause": "Pause", "insert": "Insert", "mute": "靜音", "volumeup": "音量 +", "volumedown": "音量 −",
    ]

    static func display(_ usage: UInt8) -> String {
        let n = HIDKeys.name(for: usage)
        if let s = special[n] { return s }
        return n.uppercased()
    }

    /// Short text for a whole binding, e.g. "⌘C", "停用", "左鍵".
    static func describe(_ b: ButtonBinding) -> String {
        switch ActionKind(b) {
        case .disabled: return "停用"
        case .keyboard:
            return Modifiers.symbols(b.modifier) + (b.key != 0 ? display(b.key) : "")
        case .simple(let c):
            return ActionKind.groups.joined().first { $0.0 == .simple(c) }?.1 ?? b.humanDescription
        case .custom: return b.humanDescription
        }
    }
}

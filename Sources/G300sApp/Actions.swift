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

    static var groups: [[(ActionKind, String)]] {
        [
            [(.simple(1), L10n.tr("action.left")), (.simple(2), L10n.tr("action.right")), (.simple(3), L10n.tr("action.middle"))],
            [(.simple(4), L10n.tr("action.back")), (.simple(5), L10n.tr("action.forward"))]
                + (6...9).map { n -> (ActionKind, String) in (.simple(UInt8(n)), L10n.tr("action.button", n)) },
            [(.simple(0x0A), L10n.tr("action.dpiUp")), (.simple(0x0B), L10n.tr("action.dpiDown")), (.simple(0x0C), L10n.tr("action.dpiCycle")),
             (.simple(0x0E), L10n.tr("action.dpiShift")), (.simple(0x0F), L10n.tr("action.dpiDefault"))],
            [(.simple(0x0D), L10n.tr("action.profileCycle"))],
            [(.keyboard, L10n.tr("action.keyboard")), (.disabled, L10n.tr("action.disabled"))],
        ]
    }
}

enum ButtonInfo {
    static var titles: [String] {
        [L10n.tr("button.left"), L10n.tr("button.right"), L10n.tr("button.middle"), "G4", "G5", "G6", "G7", "G8", "G9"]
    }
    static var shortTitles: [String] {
        [L10n.tr("button.left.short"), L10n.tr("button.right.short"), L10n.tr("button.middle.short"),
         "G4", "G5", "G6", "G7", "G8", "G9"]
    }
    static var locations: [String] {
        [L10n.tr("location.left"), L10n.tr("location.right"), L10n.tr("location.middle"),
         L10n.tr("location.G4"), L10n.tr("location.G5"), L10n.tr("location.G6"),
         L10n.tr("location.G7"), L10n.tr("location.G8"), L10n.tr("location.G9")]
    }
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
    static var special: [String: String] { [
        "enter": "Return ↩", "esc": "Esc", "backspace": "Delete ⌫", "delete": "Forward Delete ⌦",
        "tab": "Tab ⇥", "space": L10n.tr("key.space"), "left": "←", "right": "→", "up": "↑", "down": "↓",
        "home": "Home", "end": "End", "pageup": "Page Up", "pagedown": "Page Down",
        "minus": "-", "equal": "=", "lbracket": "[", "rbracket": "]", "backslash": "\\",
        "semicolon": ";", "quote": "'", "grave": "`", "comma": ",", "period": ".", "slash": "/",
        "capslock": "Caps Lock", "printscreen": "Print Screen", "scrolllock": "Scroll Lock",
        "pause": "Pause", "insert": "Insert", "mute": L10n.tr("key.mute"), "volumeup": L10n.tr("key.volumeUp"), "volumedown": L10n.tr("key.volumeDown"),
    ] }

    static func display(_ usage: UInt8) -> String {
        let n = HIDKeys.name(for: usage)
        if let s = special[n] { return s }
        return n.uppercased()
    }

    /// Short text for a whole binding, e.g. "⌘C", "Disabled", "Left Click".
    static func describe(_ b: ButtonBinding) -> String {
        switch ActionKind(b) {
        case .disabled: return L10n.tr("action.disabled")
        case .keyboard:
            return Modifiers.symbols(b.modifier) + (b.key != 0 ? display(b.key) : "")
        case .simple(let c):
            return ActionKind.groups.joined().first { $0.0 == .simple(c) }?.1 ?? b.humanDescription
        case .custom: return b.humanDescription
        }
    }
}

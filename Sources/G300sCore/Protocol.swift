// G300s onboard-memory protocol: pure encode/decode logic.
//
// Protocol facts come from libratbag src/driver-logitech-g300.c (MIT) and
// local observation; see research.md. No device I/O happens in this module.

import Foundation

public enum G300s {
    public static let vendorID = 0x046D
    public static let productID = 0xC246
    public static let profileReportLength = 35
    public static let statusReportID: UInt8 = 0xF0
    public static let statusReportLength = 4
    public static let profileCount = 3
    public static let buttonCount = 9
    public static let buttonBase = 8 // offset of first button triple

    /// Report ID for profile 1...3 (F3/F4/F5).
    public static func reportID(forProfile n: Int) -> UInt8 {
        precondition((1...3).contains(n))
        return UInt8(0xF3 + n - 1)
    }

    /// Physical button names in report order.
    public static let buttonNames = ["left", "right", "middle", "G4", "G5", "G6", "G7", "G8", "G9"]

    public static func buttonIndex(named name: String) -> Int? {
        let n = name.lowercased()
        switch n {
        case "left", "g1", "1": return 0
        case "right", "g2", "2": return 1
        case "middle", "g3", "3": return 2
        default: break
        }
        if n.count == 2, n.hasPrefix("g"), let d = Int(n.dropFirst()), (4...9).contains(d) {
            return d - 1
        }
        return nil
    }

    /// F0 SET payload to switch active profile (libratbag set_active_profile).
    public static func switchProfileReport(_ n: Int) -> [UInt8] {
        precondition((1...3).contains(n))
        return [statusReportID, UInt8(0x80 | ((n - 1) << 4)), 0, 0]
    }
}

public enum G300sError: Error, CustomStringConvertible, Equatable {
    case invalid(String)

    public var description: String {
        switch self {
        case .invalid(let s): return s
        }
    }
}

// MARK: - Hex helpers

public func hexString(_ bytes: [UInt8], separator: String = "") -> String {
    bytes.map { String(format: "%02x", $0) }.joined(separator: separator)
}

public func bytes(fromHex s: String) throws -> [UInt8] {
    let clean = s.filter { !$0.isWhitespace && $0 != ":" && $0 != "-" }
    guard clean.count % 2 == 0 else { throw G300sError.invalid("hex string has odd length") }
    var out: [UInt8] = []
    var i = clean.startIndex
    while i < clean.endIndex {
        let j = clean.index(i, offsetBy: 2)
        guard let b = UInt8(clean[i..<j], radix: 16) else {
            throw G300sError.invalid("invalid hex: \(clean[i..<j])")
        }
        out.append(b)
        i = j
    }
    return out
}

// MARK: - Keys and modifiers

public enum HIDKeys {
    /// Modifier bitmap (standard HID keyboard modifier byte).
    public static let modifiers: [(names: [String], bit: UInt8)] = [
        (["ctrl", "control", "lctrl"], 0x01),
        (["shift", "lshift"], 0x02),
        (["alt", "opt", "option", "lalt", "lopt"], 0x04),
        (["cmd", "command", "gui", "win", "meta", "super", "lcmd", "lgui"], 0x08),
        (["rctrl", "rcontrol"], 0x10),
        (["rshift"], 0x20),
        (["ralt", "ropt", "roption"], 0x40),
        (["rcmd", "rcommand", "rgui"], 0x80),
    ]

    public static func modifierBit(_ name: String) -> UInt8? {
        let n = name.lowercased()
        return modifiers.first { $0.names.contains(n) }?.bit
    }

    public static func modifierDescription(_ m: UInt8) -> [String] {
        let display: [(UInt8, String)] = [
            (0x01, "ctrl"), (0x02, "shift"), (0x04, "alt"), (0x08, "cmd"),
            (0x10, "rctrl"), (0x20, "rshift"), (0x40, "ralt"), (0x80, "rcmd"),
        ]
        return display.filter { m & $0.0 != 0 }.map { $0.1 }
    }

    /// Canonical name -> HID usage (Usage Page 0x07).
    public static let keyTable: [(name: String, usage: UInt8)] = {
        var t: [(String, UInt8)] = []
        for (i, c) in "abcdefghijklmnopqrstuvwxyz".enumerated() { t.append((String(c), UInt8(0x04 + i))) }
        for (i, c) in "123456789".enumerated() { t.append((String(c), UInt8(0x1E + i))) }
        t.append(("0", 0x27))
        t += [("enter", 0x28), ("esc", 0x29), ("backspace", 0x2A), ("tab", 0x2B), ("space", 0x2C),
              ("minus", 0x2D), ("equal", 0x2E), ("lbracket", 0x2F), ("rbracket", 0x30),
              ("backslash", 0x31), ("semicolon", 0x33), ("quote", 0x34), ("grave", 0x35),
              ("comma", 0x36), ("period", 0x37), ("slash", 0x38), ("capslock", 0x39)]
        for i in 1...12 { t.append(("f\(i)", UInt8(0x3A + i - 1))) }
        t += [("printscreen", 0x46), ("scrolllock", 0x47), ("pause", 0x48), ("insert", 0x49),
              ("home", 0x4A), ("pageup", 0x4B), ("delete", 0x4C), ("end", 0x4D), ("pagedown", 0x4E),
              ("right", 0x4F), ("left", 0x50), ("down", 0x51), ("up", 0x52)]
        for i in 13...24 { t.append(("f\(i)", UInt8(0x68 + i - 13))) }
        t += [("mute", 0x7F), ("volumeup", 0x80), ("volumedown", 0x81)]
        return t
    }()

    static let aliases: [String: String] = [
        "return": "enter", "escape": "esc", "bksp": "backspace", "del": "delete",
        "forwarddelete": "delete", "pgup": "pageup", "pgdn": "pagedown", "pgdown": "pagedown",
        "-": "minus", "=": "equal", "[": "lbracket", "]": "rbracket", "\\": "backslash",
        ";": "semicolon", "'": "quote", "`": "grave", ",": "comma", ".": "period", "/": "slash",
        "arrowleft": "left", "arrowright": "right", "arrowup": "up", "arrowdown": "down",
        "volup": "volumeup", "voldown": "volumedown",
    ]

    public static func usage(for name: String) -> UInt8? {
        var n = name.lowercased()
        if let a = aliases[n] { n = a }
        if let hit = keyTable.first(where: { $0.name == n }) { return hit.usage }
        if n.hasPrefix("0x"), let v = UInt8(n.dropFirst(2), radix: 16) { return v }
        return nil
    }

    public static func name(for usage: UInt8) -> String {
        keyTable.first(where: { $0.usage == usage })?.name ?? String(format: "0x%02x", usage)
    }
}

// MARK: - Button actions

public struct ButtonBinding: Equatable {
    public var code: UInt8
    public var modifier: UInt8
    public var key: UInt8

    public init(code: UInt8, modifier: UInt8, key: UInt8) {
        self.code = code; self.modifier = modifier; self.key = key
    }

    public init(_ triple: ArraySlice<UInt8>) {
        let a = Array(triple)
        precondition(a.count == 3)
        self.init(code: a[0], modifier: a[1], key: a[2])
    }

    public var bytes: [UInt8] { [code, modifier, key] }

    /// True when this button is a plain left click (code 0x01, no modifier).
    public var isPlainLeftClick: Bool { code & 0x0F == 0x01 && modifier == 0 }

    static let codeNames: [UInt8: String] = [
        0x01: "left", 0x02: "right", 0x03: "middle", 0x04: "back", 0x05: "forward",
        0x06: "button6", 0x07: "button7", 0x08: "button8", 0x09: "button9",
        0x0A: "dpi-up", 0x0B: "dpi-down", 0x0C: "dpi-cycle", 0x0D: "profile-cycle",
        0x0E: "dpi-shift", 0x0F: "dpi-default",
    ]

    /// Action string, in the same syntax accepted by `parse(action:)`.
    public var actionName: String {
        let c = code & 0x0F
        if c == 0 {
            if modifier == 0 && key == 0 { return "disabled" }
            var parts = HIDKeys.modifierDescription(modifier)
            if key != 0 { parts.append(HIDKeys.name(for: key)) }
            return "key:" + parts.joined(separator: "+")
        }
        var name = Self.codeNames[c] ?? String(format: "code-0x%02x", c)
        if modifier != 0 { name = HIDKeys.modifierDescription(modifier).joined(separator: "+") + "+" + name }
        if key != 0 { name += String(format: " (key byte 0x%02x)", key) }
        return name
    }

    /// Human readable description.
    public var humanDescription: String {
        let c = code & 0x0F
        var s: String
        switch c {
        case 0:
            if modifier == 0 && key == 0 { s = L10n.tr("action.disabled") }
            else { s = L10n.tr("action.keyboardCombo", Self.comboDisplay(modifier: modifier, key: key)) }
        case 1: s = L10n.tr("action.left")
        case 2: s = L10n.tr("action.right")
        case 3: s = L10n.tr("action.middle")
        case 4: s = L10n.tr("action.back")
        case 5: s = L10n.tr("action.forward")
        case 6...9: s = L10n.tr("action.button", Int(c))
        case 0x0A: s = L10n.tr("action.dpiUp")
        case 0x0B: s = L10n.tr("action.dpiDown")
        case 0x0C: s = L10n.tr("action.dpiCycle")
        case 0x0D: s = L10n.tr("action.profileCycle")
        case 0x0E: s = L10n.tr("action.dpiShift")
        case 0x0F: s = L10n.tr("action.dpiDefault")
        default: s = "?"
        }
        if c != 0 && modifier != 0 { s = Self.comboDisplay(modifier: modifier, key: 0) + " + " + s }
        if code & 0xF0 != 0 { s += L10n.tr("action.unknownHighBits", code & 0xF0) }
        return s
    }

    static func comboDisplay(modifier: UInt8, key: UInt8) -> String {
        let symbols: [(UInt8, String)] = [
            (0x01, "Ctrl"), (0x02, "Shift"), (0x04, "Opt"), (0x08, "Cmd"),
            (0x10, "RCtrl"), (0x20, "RShift"), (0x40, "ROpt"), (0x80, "RCmd"),
        ]
        var parts = symbols.filter { modifier & $0.0 != 0 }.map { $0.1 }
        if key != 0 { parts.append(HIDKeys.name(for: key).uppercased()) }
        return parts.joined(separator: "+")
    }

    /// Parse an action string into a binding.
    public static func parse(action raw: String) throws -> ButtonBinding {
        let a = raw.trimmingCharacters(in: .whitespaces)
        let lower = a.lowercased()
        if lower.hasPrefix("key:") {
            return try parseKeyCombo(String(a.dropFirst(4)))
        }
        let simple: [String: UInt8] = [
            "left": 1, "right": 2, "middle": 3, "back": 4, "forward": 5,
            "button1": 1, "button2": 2, "button3": 3,
            "button4": 4, "button5": 5, "button6": 6, "button7": 7, "button8": 8, "button9": 9,
            "dpi-up": 0x0A, "dpi-down": 0x0B, "dpi-cycle": 0x0C, "profile-cycle": 0x0D,
            "dpi-shift": 0x0E, "dpi-default": 0x0F,
        ]
        if lower == "disabled" || lower == "none" { return ButtonBinding(code: 0, modifier: 0, key: 0) }
        if let c = simple[lower] { return ButtonBinding(code: c, modifier: 0, key: 0) }
        throw G300sError.invalid("unknown action '\(raw)'. Valid: left right middle back forward button4..9 dpi-up dpi-down dpi-cycle profile-cycle dpi-shift dpi-default disabled key:<combo>")
    }

    /// "cmd+c", "ctrl+shift+tab", "f5", "ctrl" (modifier only).
    public static func parseKeyCombo(_ combo: String) throws -> ButtonBinding {
        // Allow "+" itself? Not needed; use "equal"/"minus" names.
        let parts = combo.split(separator: "+").map { String($0).trimmingCharacters(in: .whitespaces) }
        guard !parts.isEmpty, !parts.contains(where: { $0.isEmpty }) else {
            throw G300sError.invalid("empty key combo '\(combo)'")
        }
        var mod: UInt8 = 0
        var key: UInt8 = 0
        for (i, p) in parts.enumerated() {
            let isLast = i == parts.count - 1
            if let bit = HIDKeys.modifierBit(p) {
                mod |= bit
                continue
            }
            guard isLast else {
                throw G300sError.invalid("'\(p)' is not a modifier (only one non-modifier key allowed, and it must be last)")
            }
            guard let u = HIDKeys.usage(for: p) else {
                throw G300sError.invalid("unknown key '\(p)'")
            }
            key = u
        }
        guard mod != 0 || key != 0 else { throw G300sError.invalid("empty key combo") }
        return ButtonBinding(code: 0, modifier: mod, key: key)
    }
}

// MARK: - Profile

public struct Profile: Equatable {
    public private(set) var raw: [UInt8]

    public init(raw: [UInt8]) throws {
        guard raw.count == G300s.profileReportLength else {
            throw G300sError.invalid("profile must be \(G300s.profileReportLength) bytes, got \(raw.count)")
        }
        guard (0xF3...0xF5).contains(raw[0]) else {
            throw G300sError.invalid(String(format: "unexpected report id 0x%02x (want F3/F4/F5)", raw[0]))
        }
        self.raw = raw
    }

    public var number: Int { Int(raw[0]) - 0xF3 + 1 }

    // LED
    public var ledBits: UInt8 { raw[1] & 0x07 }
    public var ledColorName: String {
        ["off", "red", "green", "yellow", "blue", "magenta", "cyan", "white"][Int(ledBits)]
    }
    public var ledUnknownBits: UInt8 { raw[1] & 0xF8 }

    // Report rate
    public var reportRateHz: Int? {
        switch raw[2] { case 0: return 1000; case 1: return 125; case 2: return 250; case 3: return 500; default: return nil }
    }

    // DPI
    public struct DPILevel: Equatable {
        public let raw: UInt8
        public var dpi: Int { Int(raw & 0x0F) * 250 }
        public var isDefault: Bool { raw & 0x80 != 0 }
        public var unknownBits: UInt8 { raw & 0x70 }
    }
    public var dpiLevels: [DPILevel] { (3...6).map { DPILevel(raw: raw[$0]) } }
    public var defaultDPIIndex: Int? { dpiLevels.firstIndex(where: { $0.isDefault }) }

    // DPI shift (byte 7; ratslap interpretation: low nibble = DPI/250, bit6 = disabled)
    public var shiftRaw: UInt8 { raw[7] }
    public var shiftDisabled: Bool { raw[7] & 0x40 != 0 || raw[7] & 0x0F == 0 }
    public var shiftDPI: Int { Int(raw[7] & 0x0F) * 250 }

    // Buttons
    public func button(_ i: Int) -> ButtonBinding {
        let o = G300s.buttonBase + i * 3
        return ButtonBinding(raw[o..<(o + 3)])
    }
    public var buttons: [ButtonBinding] { (0..<G300s.buttonCount).map(button) }

    public var hasPlainLeftClick: Bool { buttons.contains { $0.isPlainLeftClick } }

    /// Read-modify-write: replace only the 3 bytes of button `i`.
    /// The high nibble of the code byte (meaning unknown) is preserved.
    public func settingButton(_ i: Int, to b: ButtonBinding) -> Profile {
        precondition((0..<G300s.buttonCount).contains(i))
        var copy = self
        let o = G300s.buttonBase + i * 3
        copy.raw[o] = (raw[o] & 0xF0) | (b.code & 0x0F)
        copy.raw[o + 1] = b.modifier
        copy.raw[o + 2] = b.key
        return copy
    }

    /// Byte offsets that differ from another profile.
    public func diffOffsets(_ other: Profile) -> [Int] {
        (0..<raw.count).filter { raw[$0] != other.raw[$0] }
    }
}

/// Safety guard applied before every write.
public func validateForWrite(_ p: Profile) throws {
    guard p.hasPlainLeftClick else {
        throw G300sError.invalid("refusing: profile \(p.number) would have no button mapped to plain left click (0x01). Map some other button to 'left' first.")
    }
}

// MARK: - F0 status

public struct StatusReport: Equatable {
    public let raw: [UInt8]
    public init(raw: [UInt8]) { self.raw = raw }

    /// libratbag: byte1 bits 1..3 = current DPI level index.
    public var dpiIndex: Int? { raw.count > 1 ? Int((raw[1] >> 1) & 0x07) : nil }
    /// byte1 bits 4..7 as-is (libratbag compares this directly with profile index).
    public var profileNibble: Int? { raw.count > 1 ? Int(raw[1] >> 4) : nil }
    /// Best guess at the active profile (1-based): nibble with the 0x8 bit masked.
    public var activeProfile: Int? {
        guard let n = profileNibble else { return nil }
        let idx = n & 0x07
        return (0...2).contains(idx) ? idx + 1 : nil
    }
}

// MARK: - Backup file

public struct BackupFile: Codable, Equatable {
    public var tool: String = "g300s"
    public var format: Int = 1
    public var created: String
    public var device: String
    public var status: String?
    /// "1"/"2"/"3" -> 35-byte hex (including report id)
    public var profiles: [String: String]

    public init(created: String, device: String, status: [UInt8]?, profiles: [Profile]) {
        self.created = created
        self.device = device
        self.status = status.map { hexString($0) }
        var d: [String: String] = [:]
        for p in profiles { d[String(p.number)] = hexString(p.raw) }
        self.profiles = d
    }

    public func decodedProfiles() throws -> [Profile] {
        try profiles.keys.sorted().map { k in
            guard let n = Int(k), (1...3).contains(n) else { throw G300sError.invalid("bad profile key '\(k)' in backup") }
            let p = try Profile(raw: try bytes(fromHex: profiles[k]!))
            guard p.number == n else { throw G300sError.invalid("profile \(k) in backup has report id for profile \(p.number)") }
            return p
        }
    }

    public func encoded() throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(self)
    }

    public static func decode(_ data: Data) throws -> BackupFile {
        let b = try JSONDecoder().decode(BackupFile.self, from: data)
        guard b.tool == "g300s" else { throw G300sError.invalid("not a g300s backup file") }
        return b
    }
}

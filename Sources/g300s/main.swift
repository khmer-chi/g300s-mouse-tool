// g300s: configure Logitech G300s (046d:c246) onboard memory on macOS.

import Foundation
import G300sCore

let usage = """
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
"""

struct CLIError: Error, CustomStringConvertible {
    let description: String
    init(_ s: String) { description = s }
}

func stderrPrint(_ s: String) {
    FileHandle.standardError.write((s + "\n").data(using: .utf8)!)
}

func timestamp(forFilename: Bool) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = forFilename ? "yyyyMMdd-HHmmss" : "yyyy-MM-dd'T'HH:mm:ssXXX"
    return f.string(from: Date())
}

// MARK: - Output

func describe(_ p: Profile, status: StatusReport?) -> String {
    var lines: [String] = []
    let active = status?.activeProfile == p.number ? "  ← 目前使用中" : ""
    lines.append(String(format: "設定檔 %d（report 0x%02X）%@", p.number, p.raw[0], active))
    var led = "  LED 顏色：\(p.ledColorName)"
    if p.ledUnknownBits != 0 { led += String(format: "（未知高位 0x%02x）", p.ledUnknownBits) }
    lines.append(led)
    lines.append("  回報率：" + (p.reportRateHz.map { "\($0) Hz" } ?? String(format: "未知 (0x%02x)", p.raw[2])))
    let dpis = p.dpiLevels.enumerated().map { i, d -> String in
        var s = "\(d.dpi)"
        if d.isDefault { s += "*" }
        if d.unknownBits != 0 { s += String(format: "(?0x%02x)", d.unknownBits) }
        return s
    }
    lines.append("  DPI 檔位：" + dpis.joined(separator: " / ") + "   （* = 預設）")
    lines.append(String(format: "  DPI Shift：%@  (raw 0x%02x)",
                        p.shiftDisabled ? "停用" : "\(p.shiftDPI) DPI", p.shiftRaw))
    lines.append("  按鍵：")
    for (i, b) in p.buttons.enumerated() {
        let name = G300s.buttonNames[i].padding(toLength: 7, withPad: " ", startingAt: 0)
        let act = b.actionName.padding(toLength: 18, withPad: " ", startingAt: 0)
        lines.append("    \(name) \(act) \(hexString(b.bytes, separator: " "))   \(b.humanDescription)")
    }
    lines.append("  原始：" + hexString(p.raw, separator: " "))
    return lines.joined(separator: "\n")
}

func describeStatus(_ s: StatusReport) -> String {
    var t = "F0 狀態：\(hexString(s.raw, separator: " "))"
    if let ap = s.activeProfile, let di = s.dpiIndex {
        t += String(format: "  → 目前設定檔 %d、DPI 檔位 %d（byte1 高 4 bits = 0x%x）", ap, di + 1, s.profileNibble ?? 0)
    }
    return t
}

struct JSONButton: Codable { let name: String; let action: String; let description: String; let bytes: String }
struct JSONDPI: Codable { let dpi: Int; let isDefault: Bool; let raw: String }
struct JSONProfile: Codable {
    let profile: Int; let active: Bool; let led: String; let reportRateHz: Int?
    let dpiLevels: [JSONDPI]; let dpiShift: Int?; let dpiShiftRaw: String
    let buttons: [JSONButton]; let raw: String
}
struct JSONRead: Codable {
    let device: String; let status: String; let activeProfile: Int?; let activeDPILevel: Int?
    let profiles: [JSONProfile]
}

func jsonRead(device: String, status: StatusReport, profiles: [Profile]) throws -> String {
    let out = JSONRead(
        device: device,
        status: hexString(status.raw),
        activeProfile: status.activeProfile,
        activeDPILevel: status.dpiIndex.map { $0 + 1 },
        profiles: profiles.map { p in
            JSONProfile(
                profile: p.number, active: status.activeProfile == p.number,
                led: p.ledColorName, reportRateHz: p.reportRateHz,
                dpiLevels: p.dpiLevels.map { JSONDPI(dpi: $0.dpi, isDefault: $0.isDefault, raw: String(format: "%02x", $0.raw)) },
                dpiShift: p.shiftDisabled ? nil : p.shiftDPI,
                dpiShiftRaw: String(format: "%02x", p.shiftRaw),
                buttons: p.buttons.enumerated().map { i, b in
                    JSONButton(name: G300s.buttonNames[i], action: b.actionName,
                               description: b.humanDescription, bytes: hexString(b.bytes))
                },
                raw: hexString(p.raw))
        })
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    return String(data: try enc.encode(out), encoding: .utf8)!
}

// MARK: - Backups and writing

func saveBackup(_ dev: G300sDevice, profiles: [Profile], status: StatusReport?, to url: URL) throws {
    let b = BackupFile(created: timestamp(forFilename: false), device: dev.productName,
                       status: status?.raw, profiles: profiles)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try b.encoded().write(to: url)
}

func autoBackup(_ dev: G300sDevice, profiles: [Profile], status: StatusReport?) throws -> URL {
    let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".g300s-backups")
    let url = dir.appendingPathComponent("\(timestamp(forFilename: true)).json")
    try saveBackup(dev, profiles: profiles, status: status, to: url)
    return url
}

func printDiff(old: Profile, new: Profile) {
    let offs = old.diffOffsets(new)
    print("設定檔 \(old.number)：\(offs.count) 個 byte 會改變")
    for i in 0..<G300s.buttonCount {
        let o = old.button(i), n = new.button(i)
        if o != n {
            print("  \(G300s.buttonNames[i]): \(hexString(o.bytes, separator: " ")) (\(o.actionName)) → \(hexString(n.bytes, separator: " ")) (\(n.actionName))")
        }
    }
    let others = offs.filter { $0 < G300s.buttonBase }
    for off in others {
        print(String(format: "  byte %d: 0x%02x → 0x%02x", off, old.raw[off], new.raw[off]))
    }
    print("  舊：" + hexString(old.raw, separator: " "))
    print("  新：" + hexString(new.raw, separator: " "))
}

/// Writes each changed profile, waits, reads back and compares. Returns true if all verified.
func writeAndVerify(_ dev: G300sDevice, changes: [(old: Profile, new: Profile)]) throws -> Bool {
    var ok = true
    for (_, new) in changes {
        try validateForWrite(new)
        print("寫入設定檔 \(new.number)…")
        try dev.setFeature(new.raw)
        Thread.sleep(forTimeInterval: 0.5)
        let back = try dev.readProfile(new.number)
        if back == new {
            print("  ✓ 讀回一致")
        } else {
            ok = false
            print("  ✗ 讀回不一致！差異位置：\(back.diffOffsets(new))")
            print("    預期：" + hexString(new.raw, separator: " "))
            print("    讀回：" + hexString(back.raw, separator: " "))
        }
    }
    return ok
}

// MARK: - Argument parsing

struct Args {
    var positional: [String] = []
    var options: [(String, String?)] = []
    var flags: Set<String> = []

    init(_ argv: ArraySlice<String>, valueOptions: Set<String>) throws {
        var it = argv.makeIterator()
        while let a = it.next() {
            if a.hasPrefix("--") {
                let name = String(a.dropFirst(2))
                if let eq = name.firstIndex(of: "=") {
                    options.append((String(name[..<eq]), String(name[name.index(after: eq)...])))
                } else if valueOptions.contains(name) {
                    guard let v = it.next() else { throw CLIError("--\(name) 需要一個值") }
                    options.append((name, v))
                } else {
                    flags.insert(name)
                }
            } else {
                positional.append(a)
            }
        }
    }

    func values(_ name: String) -> [String] { options.filter { $0.0 == name }.compactMap { $0.1 } }
    func value(_ name: String) -> String? { values(name).last }
}

func parseProfileNumber(_ s: String?) throws -> Int {
    guard let s, let n = Int(s), (1...3).contains(n) else { throw CLIError("設定檔編號必須是 1、2 或 3") }
    return n
}

// MARK: - Commands

func cmdRead(_ args: Args) throws {
    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let profiles = try dev.readAllProfiles()
    if args.flags.contains("json") {
        print(try jsonRead(device: dev.productName, status: status, profiles: profiles))
        return
    }
    print("裝置：\(dev.productName)（046d:c246）")
    print(describeStatus(status))
    for p in profiles {
        print("")
        print(describe(p, status: status))
    }
}

func cmdBackup(_ args: Args) throws {
    guard let path = args.positional.first else { throw CLIError("用法：g300s backup <file>") }
    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let profiles = try dev.readAllProfiles()
    let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    try saveBackup(dev, profiles: profiles, status: status, to: url)
    print("已備份 3 個設定檔到 \(url.path)")
}

func cmdSet(_ args: Args) throws {
    let n = try parseProfileNumber(args.value("profile"))
    let buttons = args.values("button"), actions = args.values("action")
    guard !buttons.isEmpty, buttons.count == actions.count else {
        throw CLIError("需要成對的 --button 與 --action（例如 --button G4 --action left）")
    }
    var edits: [(Int, ButtonBinding)] = []
    for (b, a) in zip(buttons, actions) {
        guard let idx = G300s.buttonIndex(named: b) else {
            throw CLIError("不認得的按鍵 '\(b)'，可用：left right middle G4 G5 G6 G7 G8 G9")
        }
        edits.append((idx, try ButtonBinding.parse(action: a)))
    }

    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let profiles = try dev.readAllProfiles()
    let old = profiles[n - 1]
    var new = old
    for (idx, b) in edits { new = new.settingButton(idx, to: b) }

    if new == old {
        print("設定檔 \(n) 已經是這個設定，不用寫入。")
        return
    }
    printDiff(old: old, new: new)
    try validateForWrite(new)

    if args.flags.contains("dry-run") {
        print("（--dry-run：沒有寫入滑鼠）")
        return
    }
    let backup = try autoBackup(dev, profiles: profiles, status: status)
    print("已自動備份目前設定到 \(backup.path)")
    let ok = try writeAndVerify(dev, changes: [(old, new)])
    if !ok {
        throw CLIError("寫入後讀回不一致。可用 g300s restore \(backup.path) 還原。")
    }
}

func cmdRestore(_ args: Args) throws {
    guard let path = args.positional.first else { throw CLIError("用法：g300s restore <file> [--profile N] [--dry-run]") }
    let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    let backup = try BackupFile.decode(try Data(contentsOf: url))
    var targets = try backup.decodedProfiles()
    if let only = args.value("profile") {
        let n = try parseProfileNumber(only)
        targets = targets.filter { $0.number == n }
        guard !targets.isEmpty else { throw CLIError("備份檔裡沒有設定檔 \(n)") }
    }
    for t in targets { try validateForWrite(t) }

    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let current = try dev.readAllProfiles()
    let changes = targets.compactMap { t -> (old: Profile, new: Profile)? in
        let c = current[t.number - 1]
        return c == t ? nil : (c, t)
    }
    print("備份檔：\(url.path)（建立於 \(backup.created)）")
    if changes.isEmpty {
        print("滑鼠目前內容已與備份相同，不用寫入。")
        return
    }
    for c in changes { printDiff(old: c.old, new: c.new) }
    if args.flags.contains("dry-run") {
        print("（--dry-run：沒有寫入滑鼠）")
        return
    }
    let auto = try autoBackup(dev, profiles: current, status: status)
    print("已自動備份目前設定到 \(auto.path)")
    if !(try writeAndVerify(dev, changes: changes)) {
        throw CLIError("寫入後讀回不一致。")
    }
}

func cmdSwitch(_ args: Args) throws {
    let n = try parseProfileNumber(args.positional.first)
    let dev = try G300sDevice.find()
    try dev.setFeature(G300s.switchProfileReport(n))
    Thread.sleep(forTimeInterval: 0.2)
    let s = try dev.readStatus()
    print(describeStatus(s))
    if s.activeProfile != n {
        throw CLIError("切換後 F0 顯示的設定檔不是 \(n)，請以滑鼠燈號確認。")
    }
    print("已切換到設定檔 \(n)")
}

func cmdActions() {
    print(usage)
    print("\n修飾鍵：ctrl shift alt/opt cmd，右側版本 rctrl rshift ralt rcmd")
    print("一般鍵：" + HIDKeys.keyTable.map { $0.name }.joined(separator: " "))
    print("也可用 0xNN 直接指定 HID usage。")
}

// MARK: - Main

let argv = CommandLine.arguments
guard argv.count >= 2 else { print(usage); exit(1) }
do {
    let rest = argv.dropFirst(2)
    let args = try Args(rest, valueOptions: ["profile", "button", "action"])
    switch argv[1] {
    case "read": try cmdRead(args)
    case "backup": try cmdBackup(args)
    case "set": try cmdSet(args)
    case "restore": try cmdRestore(args)
    case "switch-profile": try cmdSwitch(args)
    case "actions": cmdActions()
    case "-h", "--help", "help": print(usage)
    default:
        stderrPrint("不認得的指令 '\(argv[1])'\n")
        print(usage)
        exit(1)
    }
} catch {
    stderrPrint("錯誤：\(error)")
    exit(1)
}

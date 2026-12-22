// g300s: configure Logitech G300s (046d:c246) onboard memory on macOS.

import Foundation
import G300sCore
import G300sHID

// CLI follows LANG / LC_ALL first, then the macOS language preference.
L10n.language = L10n.detect(useEnvironment: true)
let usage = L10n.tr("cli.usage")

struct CLIError: Error, CustomStringConvertible {
    let description: String
    init(_ s: String) { description = s }
}

func stderrPrint(_ s: String) {
    FileHandle.standardError.write((s + "\n").data(using: .utf8)!)
}

// MARK: - Output

func describe(_ p: Profile, status: StatusReport?) -> String {
    var lines: [String] = []
    let active = status?.activeProfile == p.number ? L10n.tr("cli.activeMarker") : ""
    lines.append(L10n.tr("cli.profileHeader", p.number, p.raw[0], active))
    var led = L10n.tr("cli.led", p.ledColorName)
    if p.ledUnknownBits != 0 { led += L10n.tr("cli.ledUnknownBits", p.ledUnknownBits) }
    lines.append(led)
    lines.append(L10n.tr("cli.reportRate", p.reportRateHz.map { "\($0) Hz" } ?? L10n.tr("cli.reportRateUnknown", p.raw[2])))
    let dpis = p.dpiLevels.enumerated().map { i, d -> String in
        var s = "\(d.dpi)"
        if d.isDefault { s += "*" }
        if d.unknownBits != 0 { s += String(format: "(?0x%02x)", d.unknownBits) }
        return s
    }
    lines.append(L10n.tr("cli.dpiLevels", dpis.joined(separator: " / ")))
    lines.append(L10n.tr("cli.dpiShift",
                        p.shiftDisabled ? L10n.tr("action.disabled") : "\(p.shiftDPI) DPI", p.shiftRaw))
    lines.append(L10n.tr("cli.buttons"))
    for (i, b) in p.buttons.enumerated() {
        let name = G300s.buttonNames[i].padding(toLength: 7, withPad: " ", startingAt: 0)
        let act = b.actionName.padding(toLength: 18, withPad: " ", startingAt: 0)
        lines.append("    \(name) \(act) \(hexString(b.bytes, separator: " "))   \(b.humanDescription)")
    }
    lines.append(L10n.tr("cli.raw", hexString(p.raw, separator: " ")))
    return lines.joined(separator: "\n")
}

func describeStatus(_ s: StatusReport) -> String {
    var t = L10n.tr("cli.status", hexString(s.raw, separator: " "))
    if let ap = s.activeProfile, let di = s.dpiIndex {
        t += L10n.tr("cli.statusDetail", ap, di + 1, s.profileNibble ?? 0)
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
    try Backups.save(productName: dev.productName, profiles: profiles, status: status, to: url)
}

func autoBackup(_ dev: G300sDevice, profiles: [Profile], status: StatusReport?) throws -> URL {
    try Backups.autoBackup(productName: dev.productName, profiles: profiles, status: status)
}

func printDiff(old: Profile, new: Profile) {
    let offs = old.diffOffsets(new)
    print(L10n.tr("cli.diffHeader", old.number, offs.count))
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
    print(L10n.tr("cli.diffOld", hexString(old.raw, separator: " ")))
    print(L10n.tr("cli.diffNew", hexString(new.raw, separator: " ")))
}

/// Writes each changed profile, waits, reads back and compares. Returns true if all verified.
func writeAndVerify(_ dev: G300sDevice, changes: [(old: Profile, new: Profile)]) throws -> Bool {
    var ok = true
    for (_, new) in changes {
        print(L10n.tr("cli.writing", new.number))
        let r = try dev.writeAndVerify(new)
        if r.ok {
            print(L10n.tr("cli.verified"))
        } else {
            ok = false
            print(L10n.tr("cli.mismatch", "\(r.mismatchOffsets)"))
            print(L10n.tr("cli.expected", hexString(new.raw, separator: " ")))
            print(L10n.tr("cli.readBack", hexString(r.readBack.raw, separator: " ")))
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
                    guard let v = it.next() else { throw CLIError(L10n.tr("cli.needsValue", name)) }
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
    guard let s, let n = Int(s), (1...3).contains(n) else { throw CLIError(L10n.tr("cli.badProfile")) }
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
    print(L10n.tr("cli.device", dev.productName))
    print(describeStatus(status))
    for p in profiles {
        print("")
        print(describe(p, status: status))
    }
}

func cmdBackup(_ args: Args) throws {
    guard let path = args.positional.first else { throw CLIError(L10n.tr("cli.backupUsage")) }
    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let profiles = try dev.readAllProfiles()
    let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    try saveBackup(dev, profiles: profiles, status: status, to: url)
    print(L10n.tr("cli.backedUp", url.path))
}

func cmdSet(_ args: Args) throws {
    let n = try parseProfileNumber(args.value("profile"))
    let buttons = args.values("button"), actions = args.values("action")
    guard !buttons.isEmpty, buttons.count == actions.count else {
        throw CLIError(L10n.tr("cli.setPairs"))
    }
    var edits: [(Int, ButtonBinding)] = []
    for (b, a) in zip(buttons, actions) {
        guard let idx = G300s.buttonIndex(named: b) else {
            throw CLIError(L10n.tr("cli.unknownButton", b))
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
        print(L10n.tr("cli.alreadySet", n))
        return
    }
    printDiff(old: old, new: new)
    try validateForWrite(new)

    if args.flags.contains("dry-run") {
        print(L10n.tr("cli.dryRun"))
        return
    }
    let backup = try autoBackup(dev, profiles: profiles, status: status)
    print(L10n.tr("cli.autoBackup", backup.path))
    let ok = try writeAndVerify(dev, changes: [(old, new)])
    if !ok {
        throw CLIError(L10n.tr("cli.mismatchRestore", backup.path))
    }
}

func cmdRestore(_ args: Args) throws {
    guard let path = args.positional.first else { throw CLIError(L10n.tr("cli.restoreUsage")) }
    let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    let backup = try BackupFile.decode(try Data(contentsOf: url))
    var targets = try backup.decodedProfiles()
    if let only = args.value("profile") {
        let n = try parseProfileNumber(only)
        targets = targets.filter { $0.number == n }
        guard !targets.isEmpty else { throw CLIError(L10n.tr("cli.backupMissingProfile", n)) }
    }
    for t in targets { try validateForWrite(t) }

    let dev = try G300sDevice.find()
    let status = try dev.readStatus()
    let current = try dev.readAllProfiles()
    let changes = targets.compactMap { t -> (old: Profile, new: Profile)? in
        let c = current[t.number - 1]
        return c == t ? nil : (c, t)
    }
    print(L10n.tr("cli.backupFile", url.path, backup.created))
    if changes.isEmpty {
        print(L10n.tr("cli.backupSame"))
        return
    }
    for c in changes { printDiff(old: c.old, new: c.new) }
    if args.flags.contains("dry-run") {
        print(L10n.tr("cli.dryRun"))
        return
    }
    let auto = try autoBackup(dev, profiles: current, status: status)
    print(L10n.tr("cli.autoBackup", auto.path))
    if !(try writeAndVerify(dev, changes: changes)) {
        throw CLIError(L10n.tr("cli.mismatchShort"))
    }
}

func cmdSwitch(_ args: Args) throws {
    let n = try parseProfileNumber(args.positional.first)
    let dev = try G300sDevice.find()
    let s = try dev.switchProfile(n)
    print(describeStatus(s))
    if s.activeProfile != n {
        throw CLIError(L10n.tr("cli.switchMismatch", n))
    }
    print(L10n.tr("cli.switched", n))
}

func cmdActions() {
    print(usage)
    print("\n" + L10n.tr("cli.modifiers"))
    print(L10n.tr("cli.keys", HIDKeys.keyTable.map { $0.name }.joined(separator: " ")))
    print(L10n.tr("cli.hexUsage"))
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
        stderrPrint(L10n.tr("cli.unknownCommand", argv[1]))
        print(usage)
        exit(1)
    }
} catch {
    stderrPrint(L10n.tr("cli.error", "\(error)"))
    exit(1)
}

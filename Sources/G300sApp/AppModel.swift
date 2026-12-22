// App state: device connection, profiles read from the mouse, user edits,
// and the write / backup / switch actions. All IOKit calls run off the main
// thread through `onDevice`.

import AppKit
import Foundation
import UniformTypeIdentifiers
import G300sCore
import G300sHID

enum Connection: Equatable {
    case loading
    case connected(String)
    case notFound(String)
    case noPermission
    case exclusive
    case error(String)
}

struct Banner: Equatable {
    enum Kind { case success, warning, error, info }
    var kind: Kind
    var text: String
}

@MainActor
final class AppModel: ObservableObject {
    @Published var connection: Connection = .loading
    @Published private(set) var original: [Profile] = []
    @Published var edited: [Profile] = []
    @Published private(set) var status: StatusReport?
    @Published var selectedProfile = 1
    @Published var selectedButton: Int?
    @Published private(set) var busy = false
    @Published var banner: Banner?
    @Published private(set) var recordingButton: Int?

    private var keyMonitor: Any?

    var isConnected: Bool {
        if case .connected = connection { return true }
        return false
    }

    var activeProfile: Int? { status?.activeProfile }

    // MARK: Device access

    /// Runs `body` with a freshly found device on a background thread.
    private nonisolated func onDevice<T>(_ body: @escaping (G300sDevice) throws -> T) async throws -> T {
        try await Task.detached(priority: .userInitiated) {
            let dev = try G300sDevice.find()
            defer { dev.close() }
            return try body(dev)
        }.value
    }

    private func handle(_ error: Error) {
        switch error {
        case DeviceError.notPermitted:
            connection = .noPermission
        case DeviceError.exclusive:
            connection = .exclusive
        case DeviceError.notFound(let s):
            connection = .notFound(s)
        default:
            banner = Banner(kind: .error, text: "\(error)")
        }
    }

    func refresh(resetEdits: Bool = false) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if InputMonitoringAccess.check() != .granted {
            InputMonitoringAccess.request()
        }
        do {
            let snap = try await onDevice { try $0.readSnapshot() }
            connection = .connected(snap.productName)
            status = snap.status
            // Keep the user's edits if the mouse still holds what they were based on.
            if resetEdits || snap.profiles != original || edited.count != snap.profiles.count {
                edited = snap.profiles
            }
            original = snap.profiles
        } catch {
            original = []
            edited = []
            status = nil
            if case DeviceError.io = error {
                connection = .error("\(error)")
            } else if error is DeviceError {
                handle(error)
            } else {
                connection = .error("\(error)")
            }
        }
    }

    // MARK: Editing

    // Views can render while profiles are being reloaded or after a read error, so never index blindly.
    private static let emptyBinding = ButtonBinding(code: 0, modifier: 0, key: 0)

    func binding(profile n: Int, button i: Int) -> ButtonBinding {
        guard edited.indices.contains(n - 1) else { return Self.emptyBinding }
        return edited[n - 1].button(i)
    }

    func originalBinding(profile n: Int, button i: Int) -> ButtonBinding {
        guard original.indices.contains(n - 1) else { return Self.emptyBinding }
        return original[n - 1].button(i)
    }

    func set(profile n: Int, button i: Int, to b: ButtonBinding) {
        guard edited.indices.contains(n - 1) else { return }
        edited[n - 1] = edited[n - 1].settingButton(i, to: b)
    }

    func isChanged(profile n: Int, button i: Int) -> Bool {
        guard original.indices.contains(n - 1), edited.indices.contains(n - 1) else { return false }
        return original[n - 1].button(i) != edited[n - 1].button(i)
    }

    /// True when bytes outside the button area differ (only after loading a backup).
    func settingsChanged(profile n: Int) -> Bool {
        guard original.indices.contains(n - 1), edited.indices.contains(n - 1) else { return false }
        return original[n - 1].diffOffsets(edited[n - 1]).contains { $0 < G300s.buttonBase }
    }

    func profileHasChanges(_ n: Int) -> Bool {
        original.indices.contains(n - 1) && edited.indices.contains(n - 1) && original[n - 1] != edited[n - 1]
    }

    var changedProfiles: [Profile] {
        zip(original, edited).filter { $0 != $1 }.map { $1 }
    }

    var hasChanges: Bool { !changedProfiles.isEmpty }

    /// Changed profiles that would leave no plain left click (write is refused).
    var guardViolations: [Int] {
        changedProfiles.filter { !$0.hasPlainLeftClick }.map { $0.number }
    }

    func discardChanges() {
        stopRecording()
        edited = original
        banner = nil
    }

    /// Text for the confirmation dialog.
    func changeSummary() -> String {
        var lines: [String] = []
        for new in changedProfiles {
            let old = original[new.number - 1]
            lines.append(L10n.tr("confirm.profile", L10n.tr("profile.name", new.number)))
            for i in 0..<G300s.buttonCount where old.button(i) != new.button(i) {
                lines.append(L10n.tr("confirm.change", ButtonInfo.titles[i], KeyNames.describe(old.button(i)), KeyNames.describe(new.button(i))))
            }
            if settingsChanged(profile: new.number) {
                lines.append(L10n.tr("confirm.settingsToo"))
            }
        }
        lines.append("")
        lines.append(L10n.tr("confirm.backupNote"))
        return lines.joined(separator: "\n")
    }

    // MARK: Writing

    func apply() async {
        stopRecording()
        let targets = changedProfiles
        guard !targets.isEmpty, guardViolations.isEmpty, !busy else { return }
        let expectedCurrent = original
        busy = true
        banner = Banner(kind: .info, text: L10n.tr("banner.writing"))
        do {
            let (backup, results) = try await onDevice { dev -> (URL, [WriteResult]) in
                let snap = try dev.readSnapshot()
                guard snap.profiles == expectedCurrent else {
                    throw G300sError.invalid(L10n.tr("banner.changedSinceEdit"))
                }
                for p in targets { try validateForWrite(p) }
                let url = try Backups.autoBackup(productName: snap.productName, profiles: snap.profiles, status: snap.status)
                var results: [WriteResult] = []
                for p in targets { results.append(try dev.writeAndVerify(p)) }
                return (url, results)
            }
            busy = false
            let bad = results.filter { !$0.ok }
            let names = L10n.list(results.map { L10n.tr("profile.name", $0.expected.number) })
            // Reload so the UI shows exactly what the mouse holds now.
            // Don't clear `original` first: views would read an empty array mid-refresh and crash.
            await refresh(resetEdits: true)
            if bad.isEmpty {
                banner = Banner(kind: .success, text: L10n.tr("banner.written", names, backup.path))
            } else {
                let which = L10n.list(bad.map {
                    L10n.tr("banner.mismatchItem", L10n.tr("profile.name", $0.expected.number), "\($0.mismatchOffsets)")
                })
                banner = Banner(kind: .error, text: L10n.tr("banner.mismatch", which, backup.path))
            }
        } catch {
            busy = false
            if error is DeviceError { handle(error) }
            banner = Banner(kind: .error, text: L10n.tr("banner.writeFailed", "\(error)"))
        }
    }

    func switchToSelectedProfile() async {
        let n = selectedProfile
        guard !busy else { return }
        busy = true
        do {
            let s = try await onDevice { try $0.switchProfile(n) }
            status = s
            busy = false
            if s.activeProfile == n {
                banner = Banner(kind: .success, text: L10n.tr("banner.switched", L10n.tr("profile.name", n)))
            } else {
                banner = Banner(kind: .warning, text: L10n.tr("banner.switchUnconfirmed", "\(n)"))
            }
        } catch {
            busy = false
            handle(error)
            banner = Banner(kind: .error, text: L10n.tr("banner.switchFailed", "\(error)"))
        }
    }

    // MARK: Backups

    func exportBackup() async {
        let panel = NSSavePanel()
        panel.title = L10n.tr("panel.exportTitle")
        panel.nameFieldStringValue = "g300s-backup-\(Backups.timestamp(forFilename: true)).json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try await onDevice { dev in
                let snap = try dev.readSnapshot()
                try Backups.save(productName: snap.productName, profiles: snap.profiles, status: snap.status, to: url)
            }
            banner = Banner(kind: .success, text: L10n.tr("banner.exported", url.path))
        } catch {
            if error is DeviceError { handle(error) }
            banner = Banner(kind: .error, text: L10n.tr("banner.exportFailed", "\(error)"))
        }
    }

    /// Loads a backup into the editor. Nothing is written until the user applies.
    func loadBackup() {
        let panel = NSOpenPanel()
        panel.title = L10n.tr("panel.restoreTitle")
        panel.message = L10n.tr("panel.restoreMessage")
        panel.allowedContentTypes = [.json]
        panel.directoryURL = Backups.defaultDirectory
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let backup = try BackupFile.decode(try Data(contentsOf: url))
            let profiles = try backup.decodedProfiles()
            guard !profiles.isEmpty else { throw G300sError.invalid(L10n.tr("backup.empty")) }
            stopRecording()
            for p in profiles where edited.indices.contains(p.number - 1) {
                edited[p.number - 1] = p
            }
            if hasChanges {
                banner = Banner(kind: .info, text: L10n.tr("banner.backupLoaded", backup.created))
            } else {
                banner = Banner(kind: .info, text: L10n.tr("banner.backupSame"))
            }
        } catch {
            banner = Banner(kind: .error, text: L10n.tr("banner.backupUnreadable", "\(error)"))
        }
    }

    // MARK: Shortcut recording

    func toggleRecording(button i: Int) {
        if recordingButton == i { stopRecording(); return }
        stopRecording()
        recordingButton = i
        let profile = selectedProfile
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            guard let usage = MacKeyCodes.hidUsage(forKeyCode: event.keyCode) else {
                NSSound.beep()
                return nil
            }
            let flags = event.modifierFlags
            var mod: UInt8 = 0
            if flags.contains(.control) { mod |= 0x01 }
            if flags.contains(.shift) { mod |= 0x02 }
            if flags.contains(.option) { mod |= 0x04 }
            if flags.contains(.command) { mod |= 0x08 }
            self.set(profile: profile, button: i, to: ButtonBinding(code: 0, modifier: mod, key: usage))
            self.stopRecording()
            return nil
        }
    }

    func stopRecording() {
        if let m = keyMonitor { NSEvent.removeMonitor(m) }
        keyMonitor = nil
        recordingButton = nil
    }

    // MARK: Permission

    func openInputMonitoringSettings() {
        InputMonitoringAccess.request()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
}

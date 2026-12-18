// Higher-level device operations shared by the CLI and the GUI app:
// permission check, snapshot read, backups, write-with-verify.

import Foundation
import IOKit
import IOKit.hid
import G300sCore

/// macOS Input Monitoring (ListenEvent) permission state for this process.
public enum InputMonitoringAccess: Equatable {
    case granted, denied, unknown

    public static func check() -> InputMonitoringAccess {
        switch IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) {
        case kIOHIDAccessTypeGranted: return .granted
        case kIOHIDAccessTypeDenied: return .denied
        default: return .unknown
        }
    }

    /// Asks the system for access. Shows the prompt (or adds the app to the
    /// Input Monitoring list) the first time; returns true if already granted.
    @discardableResult
    public static func request() -> Bool {
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
    }
}

/// Everything read from the mouse in one go (GET reports only).
public struct DeviceSnapshot: Equatable {
    public let productName: String
    public let status: StatusReport
    public let profiles: [Profile]

    public init(productName: String, status: StatusReport, profiles: [Profile]) {
        self.productName = productName
        self.status = status
        self.profiles = profiles
    }
}

/// Result of writing one profile and reading it back.
public struct WriteResult: Equatable {
    public let expected: Profile
    public let readBack: Profile
    public var ok: Bool { expected == readBack }
    public var mismatchOffsets: [Int] { readBack.diffOffsets(expected) }
}

extension G300sDevice {
    public func readSnapshot() throws -> DeviceSnapshot {
        let status = try readStatus()
        let profiles = try readAllProfiles()
        return DeviceSnapshot(productName: productName, status: status, profiles: profiles)
    }

    /// Validates (left-click guard), writes one profile, waits, reads it back.
    public func writeAndVerify(_ profile: Profile, delay: TimeInterval = 0.5) throws -> WriteResult {
        try validateForWrite(profile)
        try setFeature(profile.raw)
        Thread.sleep(forTimeInterval: delay)
        return WriteResult(expected: profile, readBack: try readProfile(profile.number))
    }

    /// Switches the active profile (F0 report; not a memory write).
    public func switchProfile(_ n: Int) throws -> StatusReport {
        try setFeature(G300s.switchProfileReport(n))
        Thread.sleep(forTimeInterval: 0.2)
        return try readStatus()
    }
}

public enum Backups {
    public static func timestamp(forFilename: Bool, date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = forFilename ? "yyyyMMdd-HHmmss" : "yyyy-MM-dd'T'HH:mm:ssXXX"
        return f.string(from: date)
    }

    /// ~/.g300s-backups
    public static var defaultDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".g300s-backups")
    }

    public static func save(productName: String, profiles: [Profile], status: StatusReport?, to url: URL) throws {
        let b = BackupFile(created: timestamp(forFilename: false), device: productName,
                           status: status?.raw, profiles: profiles)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try b.encoded().write(to: url)
    }

    /// Saves to ~/.g300s-backups/<timestamp>.json and returns the URL.
    public static func autoBackup(productName: String, profiles: [Profile], status: StatusReport?) throws -> URL {
        let url = defaultDirectory.appendingPathComponent("\(timestamp(forFilename: true)).json")
        try save(productName: productName, profiles: profiles, status: status, to: url)
        return url
    }
}

// IOKit HID access for the G300s configuration interface.
// Uses IOHIDManager / IOHIDDevice directly, opened with kIOHIDOptionsTypeNone
// (never seized), so the system keeps receiving mouse/keyboard events.

import Foundation
import IOKit
import IOKit.hid
import G300sCore

public let kReturnNotPermitted = Int32(bitPattern: 0xE00002E2)
public let kReturnExclusiveAccess = Int32(bitPattern: 0xE00002C5)
public let kReturnNotPrivileged = Int32(bitPattern: 0xE00002C1)

public enum DeviceError: Error, CustomStringConvertible, LocalizedError {
    case notFound(String)
    case notPermitted
    case exclusive
    case io(String, IOReturn)

    public var errorDescription: String? { description }

    public var description: String {
        switch self {
        case .notFound(let s): return s
        case .notPermitted:
            return """
            無法開啟滑鼠（IOHIDDeviceOpen 回傳 0xE00002E2 kIOReturnNotPermitted）。
            macOS 需要「輸入監控」權限才能存取鍵盤／滑鼠類 HID 裝置：
              1. 打開「系統設定 → 隱私權與安全性 → 輸入監控（Input Monitoring）」
              2. 按「+」加入你正在用的終端機 App（Terminal、iTerm2、Ghostty、VS Code…）或「G300s 設定」App，並把開關打開
              3. 完全結束（⌘Q）該 App 再重新打開，然後重試
            Cannot open device: grant Input Monitoring to your terminal app and restart it.
            """
        case .exclusive:
            return """
            裝置被其他程式獨佔（0xE00002C5 kIOReturnExclusiveAccess）。
            常見原因是 Karabiner-Elements 對這隻滑鼠開了 Modify events：
            請到 Karabiner 的 Devices 分頁暫時取消勾選 G300s 後再試。
            """
        case .io(let what, let r):
            return String(format: "%@ 失敗：IOReturn 0x%08x", what, UInt32(bitPattern: r))
        }
    }
}

public final class G300sDevice {
    public let device: IOHIDDevice
    public let manager: IOHIDManager
    public private(set) var isOpen = false

    public var productName: String {
        (IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String) ?? "G300s"
    }

    private init(manager: IOHIDManager, device: IOHIDDevice) {
        self.manager = manager
        self.device = device
    }

    deinit { close() }

    public static func intProp(_ d: IOHIDDevice, _ key: String) -> Int? {
        IOHIDDeviceGetProperty(d, key as CFString) as? Int
    }

    /// Does this interface expose the vendor collection 0xFF80 alongside keyboard 1/6?
    public static func isConfigInterface(_ d: IOHIDDevice) -> Bool {
        var pairs: [(Int, Int)] = []
        if let arr = IOHIDDeviceGetProperty(d, kIOHIDDeviceUsagePairsKey as CFString) as? [[String: Any]] {
            for p in arr {
                if let up = p[kIOHIDDeviceUsagePageKey] as? Int, let u = p[kIOHIDDeviceUsageKey] as? Int {
                    pairs.append((up, u))
                }
            }
        }
        let hasVendor = pairs.contains { $0.0 == 0xFF80 }
        let hasKeyboard = pairs.contains { $0.0 == 1 && $0.1 == 6 }
            || (intProp(d, kIOHIDPrimaryUsagePageKey) == 1 && intProp(d, kIOHIDPrimaryUsageKey) == 6)
        let featureSize = intProp(d, kIOHIDMaxFeatureReportSizeKey) ?? 0
        return featureSize >= G300s.profileReportLength && (hasVendor || hasKeyboard)
    }

    public static func find() throws -> G300sDevice {
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let match: [String: Any] = [
            kIOHIDVendorIDKey: G300s.vendorID,
            kIOHIDProductIDKey: G300s.productID,
        ]
        IOHIDManagerSetDeviceMatching(mgr, match as CFDictionary)
        let set = (IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>) ?? []
        if set.isEmpty {
            throw DeviceError.notFound("找不到 Logitech G300s（USB 046d:c246）。請確認滑鼠已接上。")
        }
        guard let dev = set.first(where: isConfigInterface) else {
            throw DeviceError.notFound("找到 G300s，但沒有找到含 35-byte feature report 的設定介面（usage 1/6 + 0xFF80）。")
        }
        return G300sDevice(manager: mgr, device: dev)
    }

    public func open() throws {
        if isOpen { return }
        let r = IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone))
        if r == kIOReturnSuccess { isOpen = true; return }
        if r == kReturnNotPermitted || r == kReturnNotPrivileged {
            // Registers the calling app in the Input Monitoring list (may show a prompt).
            _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
            throw DeviceError.notPermitted
        }
        if r == kReturnExclusiveAccess { throw DeviceError.exclusive }
        throw DeviceError.io("IOHIDDeviceOpen", r)
    }

    public func close() {
        if isOpen {
            IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
            isOpen = false
        }
    }

    /// GET_REPORT(Feature). Returns bytes with the report ID at index 0.
    public func getFeature(_ id: UInt8, length: Int) throws -> [UInt8] {
        try open()
        var buf = [UInt8](repeating: 0, count: length)
        buf[0] = id
        var len = CFIndex(length)
        let r = IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, CFIndex(id), &buf, &len)
        if r != kIOReturnSuccess {
            if r == kReturnNotPermitted { throw DeviceError.notPermitted }
            throw DeviceError.io(String(format: "GET feature 0x%02X", id), r)
        }
        var out = Array(buf.prefix(Int(len)))
        // IOKit normally keeps the report ID at byte 0 for numbered reports;
        // if it was stripped, put it back.
        if out.count == length - 1 { out.insert(id, at: 0) }
        guard out.count == length, out[0] == id else {
            throw DeviceError.io(String(format: "GET feature 0x%02X: unexpected reply %@ (len %d)", id, hexString(out, separator: " "), out.count), kIOReturnSuccess)
        }
        return out
    }

    /// SET_REPORT(Feature). `data` must start with the report ID.
    public func setFeature(_ data: [UInt8]) throws {
        try open()
        precondition(!data.isEmpty)
        let id = data[0]
        let r = data.withUnsafeBufferPointer { p in
            IOHIDDeviceSetReport(device, kIOHIDReportTypeFeature, CFIndex(id), p.baseAddress!, data.count)
        }
        if r != kIOReturnSuccess {
            if r == kReturnNotPermitted { throw DeviceError.notPermitted }
            throw DeviceError.io(String(format: "SET feature 0x%02X", id), r)
        }
    }

    public func readProfile(_ n: Int) throws -> Profile {
        try Profile(raw: try getFeature(G300s.reportID(forProfile: n), length: G300s.profileReportLength))
    }

    public func readAllProfiles() throws -> [Profile] {
        try (1...G300s.profileCount).map(readProfile)
    }

    public func readStatus() throws -> StatusReport {
        StatusReport(raw: try getFeature(G300s.statusReportID, length: G300s.statusReportLength))
    }
}

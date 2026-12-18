import XCTest
@testable import G300sCore

final class CoreTests: XCTestCase {
    // Example F5 profile from the protocol notes (blue, 500 Hz, 500/*1000/1500/2000, shift disabled).
    let sample: [UInt8] = try! bytes(fromHex:
        "f5 04 03 02 84 06 08 44 010000 020000 030000 040000 050000 060000 070000 080000 090000")

    func testDecodeProfile() throws {
        let p = try Profile(raw: sample)
        XCTAssertEqual(p.number, 3)
        XCTAssertEqual(p.ledColorName, "blue")
        XCTAssertEqual(p.reportRateHz, 500)
        XCTAssertEqual(p.dpiLevels.map { $0.dpi }, [500, 1000, 1500, 2000])
        XCTAssertEqual(p.defaultDPIIndex, 1)
        XCTAssertTrue(p.shiftDisabled)
        XCTAssertEqual(p.buttons.map { $0.actionName },
                       ["left", "right", "middle", "back", "forward", "button6", "button7", "button8", "button9"])
        XCTAssertTrue(p.hasPlainLeftClick)
    }

    func testRejectsBadLength() {
        XCTAssertThrowsError(try Profile(raw: Array(sample.prefix(34))))
        var bad = sample; bad[0] = 0x12
        XCTAssertThrowsError(try Profile(raw: bad))
    }

    func testParseActions() throws {
        XCTAssertEqual(try ButtonBinding.parse(action: "left").bytes, [1, 0, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "back").bytes, [4, 0, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "button9").bytes, [9, 0, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "dpi-shift").bytes, [0x0E, 0, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "disabled").bytes, [0, 0, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:cmd+c").bytes, [0, 0x08, 0x06])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:Ctrl+Shift+Tab").bytes, [0, 0x03, 0x2B])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:f12").bytes, [0, 0, 0x45])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:rcmd+left").bytes, [0, 0x80, 0x50])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:ctrl").bytes, [0, 0x01, 0])
        XCTAssertEqual(try ButtonBinding.parse(action: "key:opt+space").bytes, [0, 0x04, 0x2C])
        XCTAssertThrowsError(try ButtonBinding.parse(action: "key:c+cmd"))
        XCTAssertThrowsError(try ButtonBinding.parse(action: "key:cmd+nope"))
        XCTAssertThrowsError(try ButtonBinding.parse(action: "key:"))
        XCTAssertThrowsError(try ButtonBinding.parse(action: "jump"))
    }

    func testActionNameRoundTrip() throws {
        for a in ["left", "right", "middle", "back", "forward", "button6", "dpi-up", "dpi-down",
                  "dpi-cycle", "profile-cycle", "dpi-shift", "dpi-default", "disabled",
                  "key:cmd+c", "key:ctrl+shift+tab", "key:ctrl", "key:f5"] {
            XCTAssertEqual(try ButtonBinding.parse(action: a).actionName, a)
        }
    }

    func testButtonNames() {
        XCTAssertEqual(G300s.buttonIndex(named: "left"), 0)
        XCTAssertEqual(G300s.buttonIndex(named: "G4"), 3)
        XCTAssertEqual(G300s.buttonIndex(named: "g9"), 8)
        XCTAssertNil(G300s.buttonIndex(named: "G10"))
        XCTAssertNil(G300s.buttonIndex(named: "G0"))
    }

    func testReadModifyWriteTouchesOnlyThreeBytes() throws {
        var raw = sample
        raw[1] = 0xF4 // unknown LED high bits must survive
        raw[8 + 3 * 3] = 0x34 // G4 code byte with unknown high nibble
        let p = try Profile(raw: raw)
        let q = p.settingButton(3, to: try ButtonBinding.parse(action: "key:cmd+c"))
        XCTAssertEqual(p.diffOffsets(q), [17, 18, 19].filter { p.raw[$0] != q.raw[$0] })
        XCTAssertTrue(Set(p.diffOffsets(q)).isSubset(of: [17, 18, 19]))
        XCTAssertEqual(Array(q.raw[17...19]), [0x30, 0x08, 0x06]) // high nibble preserved
        XCTAssertEqual(q.raw[1], 0xF4)
        XCTAssertEqual(q.button(3).actionName, "key:cmd+c")
    }

    func testLeftClickGuard() throws {
        let p = try Profile(raw: sample)
        let noLeft = p.settingButton(0, to: try ButtonBinding.parse(action: "right"))
        XCTAssertThrowsError(try validateForWrite(noLeft))
        // Moving left click to G4 first makes it legal.
        let moved = noLeft.settingButton(3, to: try ButtonBinding.parse(action: "left"))
        XCTAssertNoThrow(try validateForWrite(moved))
        // ctrl+left is not a plain left click.
        let ctrlLeft = noLeft.settingButton(3, to: ButtonBinding(code: 1, modifier: 1, key: 0))
        XCTAssertThrowsError(try validateForWrite(ctrlLeft))
    }

    func testStatusDecode() {
        // 0x92 = 1001 0010: profile nibble 0x9 -> profile 2, dpi index 1
        let s = StatusReport(raw: [0xF0, 0x92, 0, 0])
        XCTAssertEqual(s.activeProfile, 2)
        XCTAssertEqual(s.dpiIndex, 1)
        let s0 = StatusReport(raw: [0xF0, 0x04, 0, 0])
        XCTAssertEqual(s0.activeProfile, 1)
        XCTAssertEqual(s0.dpiIndex, 2)
        XCTAssertEqual(G300s.switchProfileReport(1), [0xF0, 0x80, 0, 0])
        XCTAssertEqual(G300s.switchProfileReport(3), [0xF0, 0xA0, 0, 0])
    }

    func testBackupRoundTrip() throws {
        let p3 = try Profile(raw: sample)
        var r1 = sample; r1[0] = 0xF3
        let p1 = try Profile(raw: r1)
        let b = BackupFile(created: "2026-12-18T00:00:00+08:00", device: "G300s", status: [0xF0, 0x80, 0, 0], profiles: [p1, p3])
        let decoded = try BackupFile.decode(try b.encoded())
        XCTAssertEqual(decoded, b)
        XCTAssertEqual(try decoded.decodedProfiles(), [p1, p3])
    }

    func testBackupRejectsMismatchedID() throws {
        var b = BackupFile(created: "x", device: "G300s", status: nil, profiles: [try Profile(raw: sample)])
        b.profiles = ["1": hexString(sample)] // F5 bytes under key 1
        XCTAssertThrowsError(try b.decodedProfiles())
    }

    func testMacKeyCodes() {
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x08), 0x06) // C
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x00), 0x04) // A
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x1D), 0x27) // 0
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x30), 0x2B) // Tab
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x7B), 0x50) // Left arrow
        XCTAssertEqual(MacKeyCodes.hidUsage(forKeyCode: 0x7A), 0x3A) // F1
        XCTAssertNil(MacKeyCodes.hidUsage(forKeyCode: 0x37)) // Command alone
    }
}

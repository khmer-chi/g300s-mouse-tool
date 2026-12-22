import Foundation
import XCTest
@testable import G300sCore

final class LocalizationTests: XCTestCase {
    override func tearDown() {
        L10n.language = .en
        super.tearDown()
    }

    private static let cjk = try! NSRegularExpression(pattern: "[\\u3000-\\u303F\\u4E00-\\u9FFF\\uFF00-\\uFFEF]")
    private static let placeholder = try! NSRegularExpression(pattern: "%(?:\\d+\\$)?[-+ 0#]*\\d*(?:hh|h|ll|l)?[@dDiuUxXsf%]")

    private func matches(_ re: NSRegularExpression, _ s: String) -> [String] {
        re.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { String(s[Range($0.range, in: s)!]) }
    }

    func testEveryKeyHasBothLanguages() {
        XCTAssertFalse(L10n.table.isEmpty)
        for (key, entry) in L10n.table {
            XCTAssertFalse(entry.en.trimmingCharacters(in: .whitespaces).isEmpty, "\(key): English missing")
            XCTAssertFalse(entry.zh.trimmingCharacters(in: .whitespaces).isEmpty, "\(key): Chinese missing")
            XCTAssertTrue(matches(Self.cjk, entry.en).isEmpty, "\(key): English text contains Chinese: \(entry.en)")
            XCTAssertEqual(matches(Self.placeholder, entry.en).sorted(), matches(Self.placeholder, entry.zh).sorted(),
                           "\(key): placeholders differ between languages")
        }
    }

    /// Every L10n.tr("key") in Sources must exist in the table, and no Chinese text
    /// may be hard-coded outside Strings.swift (comments excepted).
    func testSourcesUseOnlyKnownKeysAndNoHardCodedChinese() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources")
        let keyRef = try NSRegularExpression(pattern: "L10n\\.tr\\(\"([^\"]+)\"")
        let files = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)!
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        XCTAssertGreaterThan(files.count, 5)
        var used = 0
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for m in keyRef.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let key = String(text[Range(m.range(at: 1), in: text)!])
                XCTAssertNotNil(L10n.table[key], "\(file.lastPathComponent): unknown key \(key)")
                used += 1
            }
            guard file.lastPathComponent != "Strings.swift" else { continue }
            for (n, line) in text.components(separatedBy: "\n").enumerated() {
                let code = line.components(separatedBy: "//").first ?? line
                XCTAssertTrue(matches(Self.cjk, code).isEmpty,
                              "\(file.lastPathComponent):\(n + 1) has hard-coded Chinese; move it to Strings.swift")
            }
        }
        XCTAssertGreaterThan(used, 50)
    }

    func testLanguageDetection() {
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: [:], preferredLanguages: ["zh-Hant-TW"]), .zhHant)
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: [:], preferredLanguages: ["zh-Hans-CN", "en"]), .zhHant)
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: [:], preferredLanguages: ["en-US", "zh-Hant"]), .en)
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: [:], preferredLanguages: ["ja-JP"]), .en)
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: [:], preferredLanguages: []), .en)
        // The app ignores LANG; the CLI uses it first.
        XCTAssertEqual(L10n.detect(useEnvironment: false, environment: ["LANG": "zh_TW.UTF-8"], preferredLanguages: ["en"]), .en)
        XCTAssertEqual(L10n.detect(useEnvironment: true, environment: ["LANG": "zh_TW.UTF-8"], preferredLanguages: ["en"]), .zhHant)
        XCTAssertEqual(L10n.detect(useEnvironment: true, environment: ["LANG": "en_US.UTF-8"], preferredLanguages: ["zh-Hant"]), .en)
        XCTAssertEqual(L10n.detect(useEnvironment: true, environment: ["LC_ALL": "en_US.UTF-8", "LANG": "zh_TW.UTF-8"],
                                   preferredLanguages: ["zh-Hant"]), .en)
        // C / POSIX locale means "not set": fall back to the macOS preference.
        XCTAssertEqual(L10n.detect(useEnvironment: true, environment: ["LANG": "C.UTF-8"], preferredLanguages: ["zh-Hant"]), .zhHant)
    }

    func testTranslateAndFormat() throws {
        L10n.language = .en
        XCTAssertEqual(L10n.tr("profile.name", 2), "Profile 2")
        XCTAssertEqual(L10n.list(["a", "b"]), "a, b")
        XCTAssertEqual(try ButtonBinding.parse(action: "button6").humanDescription, "Button 6")
        XCTAssertEqual(L10n.tr("no.such.key"), "no.such.key")
        L10n.language = .zhHant
        XCTAssertEqual(L10n.tr("profile.name", 2), "設定檔 2")
        XCTAssertEqual(L10n.list(["a", "b"]), "a、b")
        XCTAssertEqual(try ButtonBinding.parse(action: "left").humanDescription, "左鍵")
    }
}

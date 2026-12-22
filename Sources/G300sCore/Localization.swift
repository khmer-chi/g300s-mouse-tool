// Localization: English + Traditional Chinese.
//
// All user-facing text lives in `L10n.table` (Strings.swift) as (en, zh) pairs,
// so the app works the same whether it runs from the .app bundle or straight
// from `swift run` (no SwiftPM resource bundle needed).
//
// Language rule: any Chinese preference (zh, zh-Hant, zh-Hans, zh-TW, ...) gives
// Traditional Chinese; everything else gives English.
//   App: first entry of the macOS preferred languages (honours `-AppleLanguages '(en)'`).
//   CLI: LC_ALL / LC_MESSAGES / LANG if set (and not C/POSIX), else the macOS preference.

import Foundation

public enum Language: String, CaseIterable {
    case en
    case zhHant = "zh-Hant"
}

public enum L10n {
    /// Current UI language. Decided once at startup; tests may override it.
    public static var language: Language = detect(useEnvironment: false)

    public static func isChinese(_ identifier: String) -> Bool {
        identifier.lowercased().hasPrefix("zh")
    }

    public static func detect(
        useEnvironment: Bool,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> Language {
        if useEnvironment {
            for name in ["LC_ALL", "LC_MESSAGES", "LANG"] {
                guard let v = environment[name], !v.isEmpty else { continue }
                if v == "C" || v.hasPrefix("C.") || v == "POSIX" { break }
                return isChinese(v) ? .zhHant : .en
            }
        }
        if let first = preferredLanguages.first, isChinese(first) { return .zhHant }
        return .en
    }

    /// Localized string for `key`, formatted with `args` (printf style: %@ %d %x ...).
    /// Unknown keys return the key itself so a typo is visible instead of crashing.
    public static func tr(_ key: String, _ args: CVarArg...) -> String {
        guard let entry = table[key] else { return key }
        let format = language == .zhHant ? entry.zh : entry.en
        return args.isEmpty ? format : String(format: format, arguments: args)
    }

    /// Joins list items with the language's separator ("a, b" / "a、b").
    public static func list(_ items: [String]) -> String {
        items.joined(separator: tr("list.separator"))
    }
}

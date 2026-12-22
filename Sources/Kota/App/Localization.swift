// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation
import SwiftUI

/// Interface language: system default, English, or Simplified Chinese.
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case english
    case chineseSimplified

    var id: String { rawValue }

    var locale: Locale {
        switch self {
        case .system: .autoupdatingCurrent
        case .english: Locale(identifier: "en_US")
        case .chineseSimplified: Locale(identifier: "zh_Hans")
        }
    }

    var bundleName: String? {
        switch self {
        case .system: nil
        case .english: "en"
        case .chineseSimplified: "zh-hans"
        }
    }

    var title: String {
        switch self {
        case .system: .localized("System")
        case .english: "English"
        case .chineseSimplified: "简体中文"
        }
    }
}

enum LocalizationSource {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var override: Bundle?
    nonisolated(unsafe) private static var chosen: AppLanguage = .system

    static var bundle: Bundle {
        lock.withLock { override } ?? .module
    }

    static var moduleBundle: Bundle { .module }
    static var language: AppLanguage { lock.withLock { chosen } }
    static var locale: Locale { lock.withLock { chosen }.locale }

    static func use(_ language: AppLanguage) {
        lock.withLock {
            chosen = language
            override = language.bundleName.flatMap(loadTable)
        }
    }

    private static func loadTable(named name: String) -> Bundle? {
        let match = Bundle.module.localizations.first {
            $0.caseInsensitiveCompare(name) == .orderedSame
        } ?? name

        if let path = Bundle.module.path(forResource: match, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }

        return Bundle.module.resourceURL
            .map { $0.appendingPathComponent("\(match).lproj") }
            .flatMap { Bundle(url: $0) }
    }
}

extension LocalizationSource {
    static var myriadUnits: (tenThousand: String, hundredMillion: String)? {
        myriadUnits(for: locale)
    }

    static func myriadUnits(for locale: Locale) -> (tenThousand: String, hundredMillion: String)? {
        let language = locale.language
        switch language.languageCode?.identifier {
        case "zh":
            let traditional = language.script?.identifier == "Hant"
                || ["TW", "HK", "MO"].contains(language.region?.identifier ?? "")
            return traditional ? ("萬", "億") : ("万", "亿")
        case "ja": return ("万", "億")
        case "ko": return ("만", "억")
        default: return nil
        }
    }
}

extension String {
    static func localized(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: LocalizationSource.bundle)
    }
}

extension Text {
    init(localized key: String.LocalizationValue) {
        self.init(String.localized(key))
    }
}

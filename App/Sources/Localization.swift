import Foundation

/// Localizes app-generated String values that SwiftUI receives after formatting.
enum L10n {
    static var locale: Locale {
        let current = Locale.current
        guard let language = Bundle.main.preferredLocalizations.first,
              Locale.Language(identifier: language).languageCode != current.language.languageCode else { return current }
        let region = current.region.map { "_\($0.identifier)" } ?? ""
        return Locale(identifier: language + region)
    }

    static func text(_ source: String) -> String {
        Bundle.main.localizedString(forKey: source, value: source, table: nil)
    }

    static func format(_ source: String, _ arguments: CVarArg...) -> String {
        String(format: text(source), locale: locale, arguments: arguments)
    }
}

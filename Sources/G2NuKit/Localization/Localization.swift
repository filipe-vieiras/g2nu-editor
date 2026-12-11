import Foundation

/// Idiomas do app. O texto-fonte é português do Brasil; o inglês vem das
/// tabelas em `EnglishStrings` (arquivos `en+*.swift`).
public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, portuguese = "pt-BR", english = "en"
    public var id: String { rawValue }

    /// Nome no próprio idioma, para o seletor.
    public var nativeName: String {
        switch self {
        case .system: L("Automático (idioma do sistema)")
        case .portuguese: "Português (Brasil)"
        case .english: "English"
        }
    }
}

public enum Lang {
    static let choiceKey = "appLanguage"

    /// Escolha feita em Ajustes (ou `.system`).
    public static var choice: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: choiceKey) ?? "") ?? .system
    }

    /// Idioma em uso nesta execução (definido na abertura do app).
    public static let isEnglish: Bool = {
        if let forced = ProcessInfo.processInfo.environment["G2NU_LANG"] { return forced.hasPrefix("en") }
        switch choice {
        case .english: return true
        case .portuguese: return false
        case .system: return !(Locale.preferredLanguages.first ?? "en").lowercased().hasPrefix("pt")
        }
    }()

    /// Guarda a escolha. Vale na próxima abertura do app (os menus do sistema
    /// também seguem, via AppleLanguages).
    public static func choose(_ language: AppLanguage) {
        let d = UserDefaults.standard
        switch language {
        case .system:
            d.removeObject(forKey: choiceKey)
            d.removeObject(forKey: "AppleLanguages")
        case .portuguese, .english:
            d.set(language.rawValue, forKey: choiceKey)
            d.set([language.rawValue], forKey: "AppleLanguages")
        }
    }
}

/// Texto traduzido. A chave é o texto em português; sem tradução, volta o próprio texto.
public func L(_ pt: String) -> String {
    guard Lang.isEnglish else { return pt }
    return EnglishStrings.all[pt] ?? pt
}

/// Texto traduzido com parâmetros no estilo `String(format:)`:
/// `%@` para texto, `%ld` para inteiro, `%.0f`/`%.1f` para número decimal.
public func L(_ pt: String, _ args: CVarArg...) -> String {
    String(format: L(pt), arguments: args)
}

/// Tabelas português → inglês, uma por área do app.
public enum EnglishStrings {
    public static let all: [String: String] = {
        var t: [String: String] = [:]
        for part in [common, main, editor, songPedal, help, effects, tone] {
            t.merge(part) { a, _ in a }
        }
        return t
    }()
}

import Foundation

struct TranslateResponse: Codable {
    struct Translation: Codable {
        var detectedSourceLanguage: String
        var text: String
    }

    let translations: [Translation]
}

struct DeepLAPI {
    static func translate(
        _ text: String,
        from sourceLang: DeepLLang,
        to targetLang: DeepLLang,
        apiKey: String
    ) async throws -> TranslateResponse {
        var request = URLRequest(url: URL(string: "https://api-free.deepl.com/v2/translate?source_lang=\(sourceLang.rawValue)&split_sentences=0&target_lang=\(targetLang.rawValue)&text=\(text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)&preserve_formatting=true")!)


        request.httpMethod = "POST"
        request.allHTTPHeaderFields = ["Authorization": "DeepL-Auth-Key \(apiKey)"]

        let (result, _) = try await URLSession.shared.data(for: request)

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        return try decoder.decode(TranslateResponse.self, from: result)

        // TODO: Enhance error propagation
        // 403: possibly wrong Auth code
        // 429: too many requests
        // 456: quota exceeded
        // 500 and higher: temporary errors in the DeepL service
    }
}

enum DeepLLang: String, CaseIterable {
    case EN
    case ZH
    case JA
    case ES
    case FR
    case DE
    case RU
    case PT_BR = "PT-BR"
    case PT_PT = "PT-PT"
    case IT
    case KO
    case TR
    case NL
    case SV
    case DA
    case NB
    case PL
    case FI
    case ID
    case EL
    case RO
    case HU
    case CS
    case SK
    case UK
    case BG
    case ET
    case LT
    case LV
    case SL
}

extension DeepLLang: Identifiable {
    var id: String { rawValue }
}

extension DeepLLang: CustomStringConvertible {
    var description: String {
        switch self {
        case .BG: return "Bulgarian"
        case .CS: return "Czech"
        case .DA: return "Danish"
        case .DE: return "German"
        case .EL: return "Greek"
        case .EN: return "English"
        case .ES: return "Spanish"
        case .ET: return "Estonian"
        case .FI: return "Finnish"
        case .FR: return "French"
        case .HU: return "Hungarian"
        case .ID: return "Indonesian"
        case .IT: return "Italian"
        case .JA: return "Japanese"
        case .KO: return "Korean"
        case .LT: return "Lithuanian"
        case .LV: return "Latvian"
        case .NB: return "Norwegian (Bokmål)"
        case .NL: return "Dutch"
        case .PL: return "Polish"
        case .PT_PT: return "Portuguese (Portugal)"
        case .PT_BR: return "Portuguese (Brazil)"
        case .RO: return "Romanian"
        case .RU: return "Russian"
        case .SK: return "Slovak"
        case .SL: return "Slovenian"
        case .SV: return "Swedish"
        case .TR: return "Turkish"
        case .UK: return "Ukrainian"
        case .ZH: return "Chinese (simplified)"
        }
    }

    var speakers: Int {
        switch self {
        case .BG: return 10_000_000
        case .CS: return 10_600_000
        case .DA: return 6_000_000
        case .DE: return 133_000_000
        case .EL: return 13_500_000
        case .EN: return 1_456_000_000
        case .ES: return 600_000_000
        case .ET: return 1_200_000
        case .FI: return 5_000_000
        case .FR: return 310_000_000
        case .HU: return 17_000_000
        case .ID: return 199_000_000
        case .IT: return 68_000_000
        case .JA: return 123_000_000
        case .KO: return 82_000_000
        case .LT: return 3_000_000
        case .LV: return 1_500_000
        case .NB: return 4_320_000
        case .NL: return 30_000_000
        case .PL: return 41_000_000
        case .PT_PT: return 10_000_000
        case .PT_BR: return 203_000_000
        case .RO: return 25_000_000
        case .RU: return 255_000_000
        case .SK: return 7_000_000
        case .SL: return 2_500_000
        case .SV: return 13_000_000
        case .TR: return 90_000_000
        case .UK: return 39_000_000
        case .ZH: return 1_350_000_000
        }
    }
}

extension DeepLLang {
    var flag: String {
        switch self {
        case .BG: return "🇧🇬"
        case .CS: return "🇨🇿"
        case .DA: return "🇩🇰"
        case .DE: return "🇩🇪"
        case .EL: return "🇬🇷"
        case .EN: return "🇺🇸"
        case .ES: return "🇪🇸"
        case .ET: return "🇪🇪"
        case .FI: return "🇫🇮"
        case .FR: return "🇫🇷"
        case .HU: return "🇭🇺"
        case .ID: return "🇮🇩"
        case .IT: return "🇮🇹"
        case .JA: return "🇯🇵"
        case .KO: return "🇰🇷"
        case .LT: return "🇱🇹"
        case .LV: return "🇱🇻"
        case .NB: return "🇳🇴"
        case .NL: return "🇳🇱"
        case .PL: return "🇵🇱"
        case .PT_PT: return "🇵🇹"
        case .PT_BR: return "🇧🇷"
        case .RO: return "🇷🇴"
        case .RU: return "🇷🇺"
        case .SK: return "🇸🇰"
        case .SL: return "🇸🇮"
        case .SV: return "🇸🇪"
        case .TR: return "🇹🇷"
        case .UK: return "🇺🇦"
        case .ZH: return "🇨🇳"
        }
    }
}

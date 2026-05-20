//
//  CatalogueParser.swift
//  Catalizer
//
//  Created by Roman Mirzoyan on 26.12.23.
//

import Foundation
import SwiftUI

enum AddTranslationError: Error, LocalizedError {
    case deviceIsNotFirst
    case deviceInPlural
    case overwritingExistingValue

    var errorDescription: String? {
        switch self {
        case .deviceIsNotFirst: "Expected device and plural variations. Device variation should go first"
        case .deviceInPlural: "Expected device and plural variations. Plural variation should be inside device one"
        case .overwritingExistingValue: "Trying to overwrite existing value"
        }
    }
}

actor Catalogue: Codable, ObservableObject {
    enum TranslationState: String, Codable {
        case new
        case needsReview = "needs_review"
        case translated

        var title: String {
            switch self {
            case .new: "New"
            case .needsReview: "Needs review"
            case .translated: "Translated"
            }
        }

        var color: Color {
            switch self {
            case .new: .blue
            case .needsReview: .orange
            case .translated: .green
            }
        }
    }

    enum ExtractionState: String, Codable {
        case stale, manual
        case extractedWithValue = "extracted_with_value"

        var title: String {
            switch self {
            case .stale: "Stale"
            case .manual: "Manual"
            case .extractedWithValue: "Extracted with value"
            }
        }
    }

    enum DeviceType: String, Codable {
        case applewatch
        case mac
        case applevision
        case iphone
        case ipod
        case ipad
        case appletv
        case other

        var title: String {
            switch self {
            case .applewatch: "Apple Watch"
            case .mac: "Mac"
            case .applevision: "Apple Vision"
            case .iphone: "iPhone"
            case .ipod: "iPod"
            case .ipad: "iPad"
            case .appletv: "Apple TV"
            case .other: "Other"
            }
        }
    }

    enum PluralType: String, Codable {
        case zero
        case one
        case many
        case few
        case other

        var title: String {
            switch self {
            case .zero: "Zero"
            case .one: "One"
            case .many: "Many"
            case .few: "Few"
            case .other: "Other"
            }
        }

        var orderValue: Int {
            switch self {
            case .zero: 0
            case .one: 1
            case .many: 2
            case .few: 3
            case .other: 4
            }
        }
    }

    class StringUnit: Codable {
        let state: TranslationState
        let value: String

        init(state: TranslationState, value: String) {
            self.state = state
            self.value = value
        }
    }

    // Used e.g. in AppShortcuts.xcstrings
    class StringSet: Codable {
        let state: TranslationState
        let values: [String]
    }

    class InputTranslation: Codable {
        class StringUnitWrapper: Codable {
            let stringUnit: StringUnit

            init(stringUnit: StringUnit) {
                self.stringUnit = stringUnit
            }
        }

        class DeviceWrapper: Codable {
            let applewatch: Localization?
            let mac: Localization?
            let applevision: Localization?
            let iphone: Localization?
            let ipod: Localization?
            let ipad: Localization?
            let appletv: Localization?
            let other: Localization?

            init(
                applewatch: Localization?,
                mac: Localization?,
                applevision: Localization?,
                iphone: Localization?,
                ipod: Localization?,
                ipad: Localization?,
                appletv: Localization?,
                other: Localization?
            ) {
                self.applewatch = applewatch
                self.mac = mac
                self.applevision = applevision
                self.iphone = iphone
                self.ipod = ipod
                self.ipad = ipad
                self.appletv = appletv
                self.other = other
            }

            func toStoring() -> [DeviceType: StoringTranslation.Localization] {
                var dict = [DeviceType: StoringTranslation.Localization]()

                dict[.applewatch] = applewatch?.toStoring()
                dict[.mac] = mac?.toStoring()
                dict[.applevision] = applevision?.toStoring()
                dict[.iphone] = iphone?.toStoring()
                dict[.ipod] = ipod?.toStoring()
                dict[.ipad] = ipad?.toStoring()
                dict[.appletv] = appletv?.toStoring()
                dict[.other] = other?.toStoring()

                return dict
            }
        }

        class PluralWrapper: Codable {
            let zero: StringUnitWrapper?
            let one: StringUnitWrapper?
            let many: StringUnitWrapper?
            let few: StringUnitWrapper?
            let other: StringUnitWrapper?

            init(
                zero: StringUnitWrapper?,
                one: StringUnitWrapper?,
                many: StringUnitWrapper?,
                few: StringUnitWrapper?,
                other: StringUnitWrapper?
            ) {
                self.zero = zero
                self.one = one
                self.many = many
                self.few = few
                self.other = other
            }

            func toStoring() -> [PluralType: StringUnit] {
                var dict = [PluralType: StringUnit]()

                dict[.zero] = zero?.stringUnit
                dict[.one] = one?.stringUnit
                dict[.few] = few?.stringUnit
                dict[.many] = many?.stringUnit
                dict[.other] = other?.stringUnit

                return dict
            }
        }

        class Variation: Codable {
            let plural: PluralWrapper?
            let device: DeviceWrapper?

            init(plural: PluralWrapper?, device: DeviceWrapper?) {
                self.plural = plural
                self.device = device
            }

            func toStoring() -> StoringTranslation.Variation {
                StoringTranslation.Variation(
                    plural: plural?.toStoring(),
                    device: device?.toStoring()
                )
            }
        }

        class Localization: Codable {
            let variations: Variation?
            let stringUnit: StringUnit?

            init(variations: Variation?, stringUnit: StringUnit?) {
                self.variations = variations
                self.stringUnit = stringUnit
            }

            func toStoring() -> StoringTranslation.Localization {
                if let unit = stringUnit {
                    return .unit(unit)
                }

                if let variation = variations {
                    return .variations(variation.toStoring())
                }

                fatalError() // TODO: Maybe it's valid and just nil?
            }
        }

        init(extractionState: ExtractionState?, comment: String?, localizations: [String : Localization]?) {
            self.extractionState = extractionState
            self.comment = comment
            self.localizations = localizations
        }

        let extractionState: ExtractionState?
        let comment: String?
        let localizations: [String: Localization]? // [lang: _]
    }

    class StoringTranslation: Codable {
        class Variation: Codable {
            var plural: [PluralType: StringUnit]?
            var device: [DeviceType: Localization]?

            init(plural: [PluralType : StringUnit]?, device: [DeviceType : Localization]?) {
                self.plural = plural
                self.device = device
            }

            func toInput() -> Catalogue.InputTranslation.Variation {
                let pluralWrapper = Catalogue.InputTranslation.PluralWrapper(
                    zero: plural?[.zero].map { InputTranslation.StringUnitWrapper(stringUnit: $0) },
                    one: plural?[.one].map { InputTranslation.StringUnitWrapper(stringUnit: $0) },
                    many: plural?[.many].map { InputTranslation.StringUnitWrapper(stringUnit: $0) },
                    few: plural?[.few].map { InputTranslation.StringUnitWrapper(stringUnit: $0) },
                    other: plural?[.other].map { InputTranslation.StringUnitWrapper(stringUnit: $0) }
                )

                let deviceWrapper = Catalogue.InputTranslation.DeviceWrapper(
                    applewatch: device?[.applewatch]?.toInput(),
                    mac: device?[.mac]?.toInput(),
                    applevision: device?[.applevision]?.toInput(),
                    iphone: device?[.iphone]?.toInput(),
                    ipod: device?[.ipod]?.toInput(),
                    ipad: device?[.ipad]?.toInput(),
                    appletv: device?[.appletv]?.toInput(),
                    other: device?[.other]?.toInput()
                )

                return Catalogue.InputTranslation.Variation(
                    plural: plural != nil ? pluralWrapper : nil,
                    device: device != nil ? deviceWrapper : nil
                )
            }
        }

        enum Localization: Codable {
            case variations(Variation)
            case unit(StringUnit)

            func toInput() -> InputTranslation.Localization {
                switch self {
                case .variations(let variation):
                    InputTranslation.Localization(
                        variations: variation.toInput(),
                        stringUnit: nil
                    )
                case .unit(let stringUnit):
                    InputTranslation.Localization(
                        variations: nil,
                        stringUnit: stringUnit
                    )
                }
            }
        }

        class LocalizationWrapper: Codable {
            let language: String
            let localization: Localization
            let presentInInput: Bool

            init(language: String, localization: Localization, presentInInput: Bool) {
                self.language = language
                self.localization = localization
                self.presentInInput = presentInInput
            }
        }

        let value: String
        let extractionState: ExtractionState?
        let comment: String?
        var localizations: [LocalizationWrapper]

        init(
            value: String,
            extractionState: ExtractionState? = nil,
            comment: String? = nil,
            localizations: [LocalizationWrapper]
        ) {
            self.value = value
            self.extractionState = extractionState
            self.comment = comment
            self.localizations = localizations
        }
    }

    let sourceLanguage: String
    let strings: [StoringTranslation]
    let version: String

    enum CodingKeys: CodingKey {
        case sourceLanguage, strings, version
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let sourceLang = try container.decode(String.self, forKey: .sourceLanguage)
        self.sourceLanguage = sourceLang
        self.version = try container.decode(String.self, forKey: .version)

        // [translation key: _]
        let stringsRaw = try container.decode([String: InputTranslation].self, forKey: .strings)

        self.strings = stringsRaw.map { stringKey, stringValue in
            let localizations: [StoringTranslation.LocalizationWrapper] = {
                let result = stringValue.localizations?.map { lang, value in
                    StoringTranslation.LocalizationWrapper(
                        language: lang,
                        localization: value.toStoring(),
                        presentInInput: true
                    )
                } ?? []

                return result + [
                    StoringTranslation.LocalizationWrapper(
                        language: sourceLang,
                        localization: StoringTranslation.Localization.unit(StringUnit(state: .new, value: stringKey)),
                        presentInInput: false
                    )
                ]
            }()

            return StoringTranslation(
                value: stringKey,
                extractionState: stringValue.extractionState,
                comment: stringValue.comment,
                localizations: localizations
            )
        }
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(sourceLanguage, forKey: .sourceLanguage)
        try container.encode(version, forKey: .version)

        let stringsRaw = strings.reduce(into: [String: InputTranslation]()) { partialTranslationResult, translation in
            let inputLocalizations: [String: InputTranslation.Localization]? = {
                let filtered = translation.localizations.filter(\.presentInInput)

                guard filtered.count > 0 else {
                    return nil // No need to include the empty object
                }
                
                return filtered.reduce(into: [:]) { partialLocalizationResult, localization in
                    partialLocalizationResult[localization.language] = localization.localization.toInput()
                }
            }()

            partialTranslationResult[translation.value] = InputTranslation(
                extractionState: translation.extractionState,
                comment: translation.comment,
                localizations: inputLocalizations
            )
        }

        try container.encode(stringsRaw, forKey: .strings)
    }

    static func initialize(from input: String) throws -> Self {
        try JSONDecoder().decode(Self.self, from: input.data(using: .utf8)!)
    }

    static func errorDescription(for error: Error) -> String? {
        switch error {
        case DecodingError.keyNotFound(_, let context):
            return "Key not found. \(context.debugDescription)\n\(context.codingPath.map({ "\"\($0.stringValue)\"" }).joined(separator: " -> "))"
        case DecodingError.valueNotFound(_, let context):
            return "Value not found. \(context.debugDescription)\n\(context.codingPath.map({ "\"\($0.stringValue)\"" }).joined(separator: " -> "))"
        case DecodingError.typeMismatch(_, let context):
            return "Type mismatch. \(context.debugDescription)\n\(context.codingPath.map({ "\"\($0.stringValue)\"" }).joined(separator: " -> "))"
        case DecodingError.dataCorrupted(let context):
            return "Data corrupted. \(context.debugDescription)\n\(context.codingPath.map({ "\"\($0.stringValue)\"" }).joined(separator: " -> "))"
        default:
            return nil
        }
    }

    func stringify() throws -> String {
        let data = try JSONEncoder().encode(self)

        return String(data: data, encoding: .utf8)!
    }

    func addTranslation(
        _ translation: String,
        pluralType: PluralType?,
        deviceType: DeviceType?,
        language: String,
        key: String
    ) throws {
        let newLocalization = StringUnit(
            state: .translated,
            value: translation
        )

        if let deviceType, let pluralType {
            let pluralVariationResult = StoringTranslation.Localization.variations(
                StoringTranslation.Variation(
                    plural: [pluralType: newLocalization],
                    device: nil
                )
            )

            let localizationWrapper = Catalogue.StoringTranslation.LocalizationWrapper(
                language: language,
                localization: StoringTranslation.Localization.variations(
                    Catalogue.StoringTranslation.Variation(
                        plural: nil,
                        device: [deviceType: pluralVariationResult]
                    )
                ),
                presentInInput: true
            )

            if let stringsForKey = strings.first(where: { $0.value == key }) {
                if let localization = stringsForKey.localizations.first(where: { $0.language == language }) {
                    guard case .variations(let deviceVariation) = localization.localization, let devices = deviceVariation.device else {
                        throw AddTranslationError.deviceIsNotFirst
                    }

                    if devices[deviceType] == nil {
                        deviceVariation.device?[deviceType] = pluralVariationResult
                    } else {
                        guard case .variations(let pluralVariation) = devices[deviceType], let plurals = pluralVariation.plural else {
                            throw AddTranslationError.deviceInPlural
                        }

                        if plurals[pluralType] == nil {
                            pluralVariation.plural?[pluralType] = newLocalization
                        } else {
                            throw AddTranslationError.overwritingExistingValue
                        }
                    }
                } else {
                    stringsForKey.localizations.append(localizationWrapper)
                }
            } else {
                strings.first(where: { $0.value == key })?.localizations = [localizationWrapper]
            }
        } else if let deviceType {
            let localizationWrapper = Catalogue.StoringTranslation.LocalizationWrapper(
                language: language,
                localization: StoringTranslation.Localization.variations(
                    Catalogue.StoringTranslation.Variation(
                        plural: nil,
                        device: [deviceType: StoringTranslation.Localization.unit(newLocalization)]
                    )
                ),
                presentInInput: true
            )

            if let stringsForKey = strings.first(where: { $0.value == key }) {
                if let localization = stringsForKey.localizations.first(where: { $0.language == language }) {
                    guard case .variations(let deviceVariation) = localization.localization, let devices = deviceVariation.device else {
                        throw AddTranslationError.deviceIsNotFirst
                    }

                    if devices[deviceType] == nil {
                        deviceVariation.device?[deviceType] = .unit(newLocalization)
                    } else {
                        throw AddTranslationError.overwritingExistingValue
                    }
                } else {
                    stringsForKey.localizations.append(localizationWrapper)
                }
            } else {
                strings.first(where: { $0.value == key })?.localizations = [
                    Catalogue.StoringTranslation.LocalizationWrapper(
                        language: language,
                        localization: StoringTranslation.Localization.variations(
                            Catalogue.StoringTranslation.Variation(
                                plural: nil, 
                                device: [deviceType: StoringTranslation.Localization.unit(newLocalization)]
                            )
                        ),
                        presentInInput: true
                    )
                ]
            }
        } else if let pluralType {
            let localizationWrapper = Catalogue.StoringTranslation.LocalizationWrapper(
                language: language,
                localization: StoringTranslation.Localization.variations(
                    Catalogue.StoringTranslation.Variation(
                        plural: [pluralType: newLocalization],
                        device: nil
                    )
                ),
                presentInInput: true
            )

            if let stringsForKey = strings.first(where: { $0.value == key }) {
                if let localization = stringsForKey.localizations.first(where: { $0.language == language }) {
                    guard case .variations(let pluralVariation) = localization.localization, let plurals = pluralVariation.plural else {
                        throw AddTranslationError.deviceIsNotFirst
                    }

                    if plurals[pluralType] == nil {
                        pluralVariation.plural?[pluralType] = newLocalization
                    } else {
                        throw AddTranslationError.overwritingExistingValue
                    }
                } else {
                    stringsForKey.localizations.append(localizationWrapper)
                }
            } else {
                strings.first(where: { $0.value == key })?.localizations = [
                    Catalogue.StoringTranslation.LocalizationWrapper(
                        language: language,
                        localization: StoringTranslation.Localization.variations(
                            Catalogue.StoringTranslation.Variation(
                                plural: [pluralType: newLocalization],
                                device: nil
                            )
                        ),
                        presentInInput: true
                    )
                ]
            }
        } else {
            let localizationWrapper = Catalogue.StoringTranslation.LocalizationWrapper(
                language: language,
                localization: StoringTranslation.Localization.unit(newLocalization),
                presentInInput: true
            )

            if let stringsForKey = strings.first(where: { $0.value == key }) {
                stringsForKey.localizations.append(localizationWrapper)
            } else {
                strings.first(where: { $0.value == key })?.localizations = [localizationWrapper]
            }
        }

        DispatchQueue.main.async {
            self.objectWillChange.send()
        }
    }
}

extension Catalogue.TranslationState: Equatable {}
extension Catalogue.ExtractionState: Equatable {}
extension Catalogue.DeviceType: Equatable {}
extension Catalogue.PluralType: Equatable {}
extension Catalogue.StoringTranslation.Localization: Equatable {}

extension Catalogue.StoringTranslation: Equatable, Comparable {
    static func == (lhs: Catalogue.StoringTranslation, rhs: Catalogue.StoringTranslation) -> Bool {
        lhs.localizations.sorted() == rhs.localizations.sorted() && lhs.value == rhs.value && lhs.extractionState == rhs.extractionState
    }

    static func < (lhs: Catalogue.StoringTranslation, rhs: Catalogue.StoringTranslation) -> Bool {
        lhs.value < rhs.value
    }
}

extension Catalogue.StringUnit: Equatable {
    static func == (lhs: Catalogue.StringUnit, rhs: Catalogue.StringUnit) -> Bool {
        lhs.state == rhs.state && lhs.value == rhs.value
    }
}

extension Catalogue.StoringTranslation.Variation: Equatable {
    static func == (
        lhs: Catalogue.StoringTranslation.Variation,
        rhs: Catalogue.StoringTranslation.Variation
    ) -> Bool {
        lhs.device == rhs.device && lhs.plural == rhs.plural
    }
}

extension Catalogue.StoringTranslation.LocalizationWrapper: Equatable, Comparable {
    static func == (
        lhs: Catalogue.StoringTranslation.LocalizationWrapper,
        rhs: Catalogue.StoringTranslation.LocalizationWrapper
    ) -> Bool {
        lhs.language == rhs.language && lhs.localization == rhs.localization
    }

    static func < (lhs: Catalogue.StoringTranslation.LocalizationWrapper, rhs: Catalogue.StoringTranslation.LocalizationWrapper) -> Bool {
        lhs.language < rhs.language
    }
}

extension Catalogue: Equatable {
    static func == (lhs: Catalogue, rhs: Catalogue) -> Bool {
        lhs.strings.sorted() == rhs.strings.sorted() && lhs.sourceLanguage == rhs.sourceLanguage && lhs.version == rhs.version
    }
}

//String(localized: "Get Started", comment: "The label on the Get Started button that appears after they sign in.")

//{
//    "sourceLanguage" : "en",
//    "strings" : {
//        "%lld, plural!" : {
//            "localizations" : {
//                "en" : {
//                    "variations" : {
//                        "device" : {
//                            "appletv" : {
//                                "stringUnit" : {
//                                    "state" : "needs_review",
//                                    "value" : "%lld, plural!"
//                                }
//                            },
//                            "applevision" : {
//                                "variations" : {
//                                    "plural" : {
//                                        "one" : {
//                                            "stringUnit" : {
//                                                "state" : "needs_review",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "other" : {
//                                            "stringUnit" : {
//                                                "state" : "needs_review",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        }
//                                    }
//                                }
//                            },
//                            "ipad" : {
//                                "variations" : {
//                                    "plural" : {
//                                        "one" : {
//                                            "stringUnit" : {
//                                                "state" : "needs_review",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "other" : {
//                                            "stringUnit" : {
//                                                "state" : "needs_review",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "zero" : {
//                                            "stringUnit" : {
//                                                "state" : "needs_review",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        }
//                                    }
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "needs_review",
//                                    "value" : "%lld, plural!"
//                                }
//                            }
//                        }
//                    }
//                },
//                "ru" : {
//                    "variations" : {
//                        "device" : {
//                            "appletv" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "%lld, plural!"
//                                }
//                            },
//                            "applevision" : {
//                                "variations" : {
//                                    "plural" : {
//                                        "few" : {
//                                            "stringUnit" : {
//                                                "state" : "translated",
//                                                "value" : "%lld тест"
//                                            }
//                                        },
//                                        "many" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "one" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "other" : {
//                                            "stringUnit" : {
//                                                "state" : "translated",
//                                                "value" : "%lld, тесты!"
//                                            }
//                                        }
//                                    }
//                                }
//                            },
//                            "ipad" : {
//                                "variations" : {
//                                    "plural" : {
//                                        "few" : {
//                                            "stringUnit" : {
//                                                "state" : "translated",
//                                                "value" : "%lld, кверти!"
//                                            }
//                                        },
//                                        "many" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "one" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "other" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        },
//                                        "zero" : {
//                                            "stringUnit" : {
//                                                "state" : "new",
//                                                "value" : "%lld, plural!"
//                                            }
//                                        }
//                                    }
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "%lld, plural!"
//                                }
//                            }
//                        }
//                    }
//                }
//            }
//        },
//        "%lld, world!" : {
//            "localizations" : {
//                "en" : {
//                    "variations" : {
//                        "plural" : {
//                            "one" : {
//                                "stringUnit" : {
//                                    "state" : "needs_review",
//                                    "value" : "%lld, world!"
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "translated",
//                                    "value" : "%lld, worlds!"
//                                }
//                            }
//                        }
//                    }
//                },
//                "ru" : {
//                    "variations" : {
//                        "plural" : {
//                            "few" : {
//                                "stringUnit" : {
//                                    "state" : "translated",
//                                    "value" : "%lld, миры!"
//                                }
//                            },
//                            "many" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "%lld, worlds!"
//                                }
//                            },
//                            "one" : {
//                                "stringUnit" : {
//                                    "state" : "translated",
//                                    "value" : "%lld мир"
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "%lld, worlds!"
//                                }
//                            }
//                        }
//                    }
//                }
//            }
//        },
//        "Empty" : {
//
//        },
//        "Hello, world!" : {
//            "localizations" : {
//                "en" : {
//                    "variations" : {
//                        "device" : {
//                            "iphone" : {
//                                "stringUnit" : {
//                                    "state" : "translated",
//                                    "value" : "Hello, iphone!"
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "Hello, world!"
//                                }
//                            }
//                        }
//                    }
//                },
//                "ru" : {
//                    "variations" : {
//                        "device" : {
//                            "iphone" : {
//                                "stringUnit" : {
//                                    "state" : "translated",
//                                    "value" : "Привет, айфон"
//                                }
//                            },
//                            "other" : {
//                                "stringUnit" : {
//                                    "state" : "new",
//                                    "value" : "Hello, world!"
//                                }
//                            }
//                        }
//                    }
//                }
//            }
//        },
//        "Normal" : {
//            "comment" : "Placeholder",
//            "localizations" : {
//                "ru" : {
//                    "stringUnit" : {
//                        "state" : "translated",
//                        "value" : "Нормально"
//                    }
//                }
//            }
//        }
//    },
//    "version" : "1.0"
//}

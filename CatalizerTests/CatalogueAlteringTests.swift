//
//  CatalogueAlteringTests.swift
//  CatalizerTests
//
//  Created by Roman Mirzoyan on 16.02.24.
//

@testable import Catalizer
import XCTest

final class CatalogueAlteringTests: XCTestCase {
    func test() async throws {
         let json = """
{
    "sourceLanguage" : "en",
    "strings" : {
        "test" : {
            "localizations" : {
                "en" : {
                    "stringUnit" : {
                        "state" : "translated",
                        "value" : "test"
                    }
                }
            }
        }
    },
    "version" : "1.0"
}
"""

        let catalogue = try Catalogue.initialize(from: json)
        let strings = await catalogue.strings

        XCTAssertEqual(strings[0].localizations.count, 1)

        try await catalogue.addTranslation(
            "тест",
            pluralType: nil,
            deviceType: nil,
            language: "ru",
            key: "test"
        )

        XCTAssertEqual(strings[0].localizations.count, 2)

        XCTAssert(strings[0].localizations.map(\.language).contains(where: ["en", "ru"].contains))

        guard case .unit(let stringUnit1) = strings[0].localizations[0].localization,
              case .unit(let stringUnit2) = strings[0].localizations[1].localization
        else {
            return XCTFail()
        }

        XCTAssert([stringUnit1, stringUnit2].map(\.state).allSatisfy({ $0 == .translated }))
        XCTAssert([stringUnit1, stringUnit2].map(\.value).contains(where: ["test", "тест"].contains))
    }
}

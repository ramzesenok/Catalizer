//
//  ContentView.swift
//  Catalizer
//
//  Created by Roman Mirzoyan on 26.12.23.
//

import UniformTypeIdentifiers
import SwiftUI

// MARK: - Ideas
// - Add missing translations mode
// - Show nicely parsed input and output with ability to copy the output as JSON
// - Option to ask for a shorter translation – use e.g. ChatGPT
// - DeepL usage info

struct ContentView: View {
    enum OutputState: Equatable {
        case empty
        case generating
        case generated(langs: Set<DeepLLang>)
        case generatedWithErrors(error: String, langs: Set<DeepLLang>)
        case error(String)
    }

    enum CatalogueState {
        case catalogue(Catalogue)
        case error(Error)
        case empty
    }

    enum SheetType: Identifiable {
        case languageSelection(Binding<Set<DeepLLang>>)
        case errorLogs([String])

        var id: String {
            switch self {
            case .languageSelection(let langs):
                Array(langs.wrappedValue).map(\.rawValue).joined()
            case .errorLogs(let logs):
                logs.joined()
            }
        }
    }

    enum InputCataloguePreviewType: Identifiable, CaseIterable {
        case raw, structured

        var title: String {
            switch self {
            case .raw: "Raw"
            case .structured: "Structured"
            }
        }

        var id: Self { self }
    }

    @Environment(\.openURL) var openURL

    @AppStorage("kUDDeepLAccessToken") private var accessToken = ""
    @State private var rawCatalogue = ""
    @State private var outputState = OutputState.empty
    @State private var selectedLanguages = Set<DeepLLang>()
    @State private var openedSheetType: SheetType?
    @State private var isCopied = false
    @State private var inputPreviewType = InputCataloguePreviewType.raw
    @State private var outputPreviewType = InputCataloguePreviewType.structured
    @State private var inputCatalogueState = CatalogueState.empty

    @ViewBuilder
    var copyCatalogueButton: some View {
        if isCopied {
            Text("\(Image(systemName: "checkmark")) Copied!")
                .task {
                    try? await Task.sleep(nanoseconds: 1000000000)

                    isCopied = false
                }
        } else if !rawCatalogue.isEmpty {
            Button("Copy raw Catalogue") {
                let pasteboard = NSPasteboard.general
                pasteboard.declareTypes([.string], owner: nil)
                NSPasteboard.general.setString(rawCatalogue, forType: .string)
                isCopied = true
            }
        }
    }

    @State private var isDroppingOverDestination = false
    @State private var shouldShowFileImporter = false

    var body: some View {
        ScrollView {
            VStack {
                HStack {
                    TextField("DeepL Access Token", text: $accessToken)
                        .textFieldStyle(.roundedBorder)

                    if accessToken.isEmpty {
                        Button("Get my Access Token") {
                            openURL(URL(string: "https://www.deepl.com/account/summary")!)
                        }
                    }
                }

                HStack {
                    copyCatalogueButton
                        .hidden()

                    Spacer()

                    Picker("Input catalogue preview type", selection: $inputPreviewType) {
                        ForEach(InputCataloguePreviewType.allCases) { type in
                            Text(type.title)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 200)

                    Spacer()

                    copyCatalogueButton
                }
                .animation(.default, value: isCopied)

                switch inputPreviewType {
                case .raw:
                    TextEditor(text: $rawCatalogue)
                        .overlay(alignment: .topLeading) {
                            if rawCatalogue.isEmpty {
                                Text("Insert your input String Catalog here:")
                                    .padding(2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(height: rawCatalogue.isEmpty ? 300 : 600)
                        .monospaced()

                    if rawCatalogue.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.largeTitle)

                            Text("Drag & Drop your String Catalog here")

                            if !isDroppingOverDestination {
                                Text("– or –")
                                    .padding(8)

                                Button("Select file") {
                                    shouldShowFileImporter = true
                                }
                            }
                        }
                        .frame(width: 400, height: 200)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(lineWidth: 2)
                                .background {
                                    if isDroppingOverDestination {
                                        RadialGradient(
                                            colors: [.green.opacity(0.05), .clear],
                                            center: .center,
                                            startRadius: 0,
                                            endRadius: 200
                                        )
                                    } else {
                                        LinearGradient(
                                            colors: [Color(nsColor: .textBackgroundColor), .clear],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                        )
                        .animation(.default, value: isDroppingOverDestination)
                        .dropDestination(for: URL.self) { items, _ in
                            guard let url = items.first else { return false }

                            applyCatalog(from: url)

                            return true
                        } isTargeted: {
                            isDroppingOverDestination = $0
                        }
                        .foregroundStyle(isDroppingOverDestination ? .green : .secondary)
                    }
                case .structured:
                    switch inputCatalogueState {
                    case .catalogue(let catalogue):
                        CatalogueListView(catalogue: catalogue)
                            .frame(height: 600)
                    case .error(let error):
                        Text("Something is wrong with the input. Catalogue couldn't be parsed")

                        if let description = Catalogue.errorDescription(for: error) {
                            Text(description)
                                .multilineTextAlignment(.center)
                                .textSelection(.enabled)
                                .padding()
                        }
                    case .empty:
                        EmptyView()
                    }
                }

                let targetLangsButtonTitle: String = {
                    if selectedLanguages.isEmpty {
                        "Select target languages..."
                    } else {
                        "Selected target languages: \(selectedLanguages.count) (\(selectedLanguages.map(\.flag).joined(separator: ", ")))"
                    }
                }()

                Button(targetLangsButtonTitle) {
                    openedSheetType = .languageSelection($selectedLanguages)
                }

                let generateButton = Button("Generate new translations", action: generate)
                    .buttonStyle(.borderedProminent)

                switch outputState {
                case .empty:
                    generateButton
                case .generating:
                    Button("Stop generation", role: .destructive, action: stopGeneration)
                        .buttonStyle(.borderedProminent)
                        .tint(.red)

                    Divider()

                    HStack(spacing: 8) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .controlSize(.small)
                        Text("Generating...")
                    }
                case .generated(let langs):
                    Text("Successfully generated translations for \(langs.map(\.rawValue).joined(separator: ", "))")

                    generateButton
                case .generatedWithErrors(let error, let langs):
                    Text("Generated translations for \(langs.map(\.rawValue).joined(separator: ", ")). Errors occurred")

                    generateButton

                    Text(error)
                        .foregroundStyle(.orange)
                case .error(let error):
                    Text(error)
                        .foregroundStyle(.red)

                    Divider()

                    generateButton
                }
            }
            .padding()
        }
        .animation(.default, value: inputPreviewType)
        .sheet(item: $openedSheetType) { item in
            switch item {
            case .languageSelection(let langs):
                LangSelectionView(selectedLanguages: langs)
            case .errorLogs(let logs):
                ErrorLogsView(logs: logs)
            }
        }
        .onChange(of: rawCatalogue, initial: false) {
            do {
                let catalog = try Catalogue.initialize(from: rawCatalogue)

                inputCatalogueState = .catalogue(catalog)

                Task {
                    let includedLanguages = await catalog.strings
                        .flatMap(\.localizations)
                        .map(\.language)
                        .compactMap({ DeepLLang(rawValue: $0.uppercased()) })

                    selectedLanguages = Set(includedLanguages)
                }
            } catch {
                inputCatalogueState = .error(error)
                selectedLanguages = Set()
            }
        }
        .fileImporter(isPresented: $shouldShowFileImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                applyCatalog(from: url)
            case .failure(let error):
                outputState = .error("Error occurred while selecting input file:\n\(error.localizedDescription)")
            }
        }
    }

    func applyCatalog(from fileURL: URL) {
        guard fileURL.pathExtension == "xcstrings" else {
            outputState = .error("Selected file is not a String Catalog")
            return
        }

        let accessedSecurely = fileURL.startAccessingSecurityScopedResource()

        do {
            rawCatalogue = try String(contentsOf: fileURL)
            inputPreviewType = .structured
        } catch {
            outputState = .error("Error occurred while parsing input file:\n\(error.localizedDescription)")
        }

        if accessedSecurely {
            fileURL.stopAccessingSecurityScopedResource()
        }
    }

    func generate() {
        outputState = .generating

        guard !rawCatalogue.isEmpty else {
            outputState = .error("Input is empty")
            return
        }

        guard !accessToken.isEmpty else {
            outputState = .error("Empty access token")
            return
        }

        guard !selectedLanguages.isEmpty else {
            outputState = .error("Please select at least 1 target language")
            return
        }

        guard case .catalogue(let inputCatalogue) = inputCatalogueState else {
            outputState = .error("Unable to parse input")
            return
        }

        Task {
            await translate(catalogue: inputCatalogue)
        }
    }

    func translate(catalogue: Catalogue) async {
        guard let sourceLang = DeepLLang(rawValue: catalogue.sourceLanguage.uppercased()) else {
            outputState = .error("Source language could not be identified")
            return
        }

        for lang in await catalogue.strings.flatMap(\.localizations).map(\.language).compactMap(DeepLLang.init(rawValue:)) {
            selectedLanguages.insert(lang)
        }

        actor ErrorLog {
            private(set) var logs = [String]()

            func addLog(_ log: String) {
                logs.append(log)
            }
        }

        let errorLog = ErrorLog()

        @Sendable func translateAndApply(
            value: String,
            language: DeepLLang,
            translationKey: String,
            pluralType: Catalogue.PluralType? = nil,
            deviceType: Catalogue.DeviceType? = nil
        ) async throws {
            print("🟢", value)
            do {
                let translation = try await DeepLAPI.translate(
                    value,
                    from: sourceLang,
                    to: language,
                    apiKey: accessToken
                ).translations[0].text

                // TODO: Sometimes it's not translated and result == text. Fix it

                try await catalogue.addTranslation(
                    translation,
                    pluralType: pluralType,
                    deviceType: deviceType,
                    language: language.rawValue.lowercased(),
                    key: translationKey
                )

                let stringified = try await catalogue.stringify()
                let prettified = await prettyPrintJSON(from: stringified)

                await MainActor.run {
                    rawCatalogue = prettified ?? stringified
                }
            } catch {
                print("🔴", error)

                throw error
            }
        }

        await withTaskGroup(of: Void.self) { group in
            for string in await catalogue.strings {
                try? await Task.sleep(for: .milliseconds(100))

                guard let sourceText = string.localizations.first(where: { $0.language.lowercased() == sourceLang.rawValue.lowercased() }) else {
                    // TODO: Report error here
                    
                    assertionFailure()

                    continue // Shoudln't happen, since we always add source translation, even if it's missing
                }

                for language in selectedLanguages.filter({ $0 != sourceLang }) {
                    if string.localizations.first(where: { $0.language.lowercased() == language.rawValue.lowercased() }) == nil {
                        group.addTask {
                            do {
                                switch sourceText.localization {
                                case .variations(let variation):
                                    if let deviceVariation = variation.device {
                                        for (deviceType, deviceLocalization) in deviceVariation {
                                            switch deviceLocalization {
                                            case .variations(let deviceInnerVariation):
                                                if let pluralVariation = deviceInnerVariation.plural {
                                                    for (pluralType, stringUnit) in pluralVariation {
                                                        try await translateAndApply(
                                                            value: stringUnit.value,
                                                            language: language,
                                                            translationKey: string.value,
                                                            pluralType: pluralType,
                                                            deviceType: deviceType
                                                        )
                                                    }
                                                } else {
                                                    // TODO: Handle as error
                                                    // Device variation cannot be here anymore
                                                    fatalError()
                                                }
                                            case .unit(let stringUnit):
                                                try await translateAndApply(
                                                    value: stringUnit.value,
                                                    language: language,
                                                    translationKey: string.value,
                                                    deviceType: deviceType
                                                )
                                            }
                                        }
                                    } else if let pluralVariation = variation.plural {
                                        for (pluralType, stringUnit) in pluralVariation {
                                            try await translateAndApply(
                                                value: stringUnit.value,
                                                language: language,
                                                translationKey: string.value,
                                                pluralType: pluralType
                                            )
                                        }
                                    } else {
                                        // TODO: Handle as error
                                        fatalError()
                                    }
                                case .unit(let stringUnit):
                                    try await translateAndApply(
                                        value: stringUnit.value,
                                        language: language,
                                        translationKey: string.value
                                    )
                                }
                            } catch {
                                // TODO: Cancel group and show error
                                // or show how many keys encountered error
                                // or depending on error show it and cancel group
                                // or continue and show amount of errors
//                                outputState = .error(error.localizedDescription)

                                await errorLog.addLog(error.localizedDescription)
                            }
                        }
                    }
                }
            }
        }

        let logs = await errorLog.logs

        if logs.isEmpty {
            outputState = .generated(langs: selectedLanguages)
            selectedLanguages.removeAll()
        } else {
            outputState = .generatedWithErrors(error: logs.joined(separator: "\n"), langs: selectedLanguages)
        }
    }

    func stopGeneration() {
        outputState = .empty
    }

    func prettyPrintJSON(from input: String) -> String? {
        do {
            let jsonObject = try JSONSerialization.jsonObject(with: Data(input.utf8), options: [])
            let prettyPrintedData = try JSONSerialization.data(withJSONObject: jsonObject, options: .prettyPrinted)

            if let prettyPrintedString = String(data: prettyPrintedData, encoding: .utf8) {
                return prettyPrintedString
            }
        } catch {
            print("Error: \(error.localizedDescription)")
        }

        return nil
    }
}

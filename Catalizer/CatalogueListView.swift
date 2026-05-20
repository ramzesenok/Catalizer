//
//  CatalogueListView.swift
//  Catalizer
//
//  Created by Roman Mirzoyan on 19.03.24.
//

// TODO @mirzroman: Add feature to not translate certain keys. Like in case of Poem Library

import SwiftUI

struct CatalogueListView: View {
    @State private var expandingStates = [String: Bool]()

    @ObservedObject var catalogue: Catalogue

    private func binding(for key: String) -> Binding<Bool> {
        Binding(
            get: { expandingStates[key, default: true] },
            set: { expandingStates[key] = $0 }
        )
    }

    private func rowButton(binding: Binding<Bool>, content: () -> some View) -> some View {
        Button {
            binding.wrappedValue.toggle()
        } label: {
            content()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func deviceView(
        for device: [Catalogue.DeviceType: Catalogue.StoringTranslation.Localization],
        disclosureExpansionPrefix: String
    ) -> some View {
        ForEach(
            Array(device.keys).sorted(by: { $0.rawValue < $1.rawValue }),
            id: \.rawValue
        ) { key in
            switch device[key]! {
            case .unit(let stringUnit):
                HStack {
                    Text("**\(key.title)**: \(stringUnit.value)")
                        .frame(maxWidth: .infinity, alignment: .leading)

                    stateView(for: stringUnit.state)
                }
            case .variations(let variation):
                if let plural = variation.plural {
                    let expansionBinding = binding(for: disclosureExpansionPrefix + key.rawValue + "plural")

                    DisclosureGroup(isExpanded: expansionBinding) {
                        pluralView(for: plural)
                    } label: {
                        rowButton(binding: expansionBinding) {
                            Text("**\(key.title)**: Plural variation")
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }

    private func pluralView(
        for plural: [Catalogue.PluralType: Catalogue.StringUnit]
    ) -> some View {
        ForEach(
            Array(plural.keys).sorted(by: { $0.orderValue < $1.orderValue }),
            id: \.rawValue
        ) { key in
            HStack {
                let stringUnit = plural[key]!

                Text("**\(key.title)**: \(stringUnit.value)")
                    .frame(maxWidth: .infinity, alignment: .leading)

                stateView(for: stringUnit.state)
            }
        }
    }

    private func stateView(for state: Catalogue.TranslationState) -> some View {
        pillView(text: state.title, color: state.color)
    }

    private func pillView(text: String, color: Color) -> some View {
        Text(text)
            .font(.callout)
            .fontWeight(.semibold)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .foregroundStyle(color)
            .background(color.opacity(0.1), in: Capsule())
    }

    var body: some View {
        List {
            ForEach(catalogue.strings.sorted(), id: \.value) { string in
                let keyValueExpansionBinding = binding(for: string.value)

                DisclosureGroup(isExpanded: keyValueExpansionBinding) {
                    ForEach(
                        string.localizations.sorted(by: { $0.language < $1.language }),
                        id: \.language
                    ) { localization in
                        let localizationLanguageExpansionBinding = binding(for: string.value + localization.language)

                        DisclosureGroup(isExpanded: localizationLanguageExpansionBinding) {
                            switch localization.localization {
                            case .unit(let stringUnit):
                                HStack {
                                    Text(stringUnit.value)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    stateView(for: stringUnit.state)
                                }
                            case .variations(let variation):
                                if let device = variation.device {
                                    let variationExpansionKey = string.value + localization.language + "device"
                                    let variationExpansionBinding = binding(for: string.value + localization.language + "device")

                                    DisclosureGroup(isExpanded: variationExpansionBinding) {
                                        deviceView(for: device, disclosureExpansionPrefix: variationExpansionKey)
                                    } label: {
                                        rowButton(binding: variationExpansionBinding) {
                                            Text("Device variation")
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                    }
                                } else if let plural = variation.plural {
                                    let variationExpansionBinding = binding(for: string.value + localization.language + "plural")

                                    DisclosureGroup(isExpanded: variationExpansionBinding) {
                                        pluralView(for: plural)
                                    } label: {
                                        rowButton(binding: variationExpansionBinding) {
                                            Text("Plural variation")
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                    }
                                } else {
                                    Text("No correct variation found")
                                }
                            }
                        } label: {
                            rowButton(binding: localizationLanguageExpansionBinding) {
                                HStack {
                                    if let fullLang = DeepLLang(rawValue: localization.language.uppercased())?.description {
                                        Text("\(fullLang) (\(Text(localization.language).bold()))")
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    } else {
                                        Text(localization.language)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }

                                    if catalogue.sourceLanguage == localization.language {
                                        pillView(text: "Source language", color: .gray)
                                    }
                                }
                            }
                        }
                    }
                } label: {
                    rowButton(binding: keyValueExpansionBinding) {
                        HStack {
                            Text("\(string.value)")

                            if let comment = string.comment {
                                Text("(\(comment))")
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if let extractionState = string.extractionState {
                                pillView(text: extractionState.title, color: .brown)
                            }
                        }
                    }
                }
            }
            .padding(4)
        }
        .animation(.default, value: expandingStates)
        .animation(.default, value: catalogue)
    }
}


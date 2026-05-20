//
//  LangSelectionView.swift
//  Catalizer
//
//  Created by Roman Mirzoyan on 19.03.24.
//

import SwiftUI

struct LangSelectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedLanguages: Set<DeepLLang>

    @State private var previouslySelectedLanguages = Set<DeepLLang>()

    @State private var hoveredLang: DeepLLang?

    @State private var tableSelection = Set<String>()

    private var populationPercentCovered: Int {
        Int(Double(selectedLanguages.map(\.speakers).reduce(0, +)) / 8_000_000_000 * 100)
    }

    var body: some View {
        VStack {
            Table(DeepLLang.allCases.sorted(by: { $0.speakers > $1.speakers }), selection: $tableSelection) {
                TableColumn("") { lang in
                    let selectionBinding = Binding<Bool>(
                        get: { selectedLanguages.contains(lang) },
                        set: { shouldSelect in
                            if shouldSelect {
                                selectedLanguages.insert(lang)
                            } else {
                                selectedLanguages.remove(lang)
                            }
                        }
                    )

                    Toggle("Selection", isOn: selectionBinding)
                        .labelsHidden()
                }
                .width(15)

                TableColumn("Language") { lang in
                    Text("\(lang.flag) \(lang.description)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }

                TableColumn("Code", value: \.rawValue)

                TableColumn("Speakers") { lang in
                    Text(lang.speakers, format: .number)
                }
            }
            .frame(width: 600, height: 400)

            Text("Around \(populationPercentCovered)% of world's population covered")

            HStack {
                if !previouslySelectedLanguages.isEmpty && selectedLanguages != previouslySelectedLanguages {
                    Button(role: .cancel) {
                        selectedLanguages = previouslySelectedLanguages
                    } label: {
                        Text("Revert")
                    }
                }

                if !selectedLanguages.isEmpty {
                    Button(role: .destructive) {
                        selectedLanguages.removeAll()
                    } label: {
                        Text("Clear")
                    }
                }

                Button {
                    dismiss()
                } label: {
                    Text("Done")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .onChange(of: tableSelection) { _, newValue in
            guard !newValue.isEmpty else { return }

            let langs = newValue.compactMap(DeepLLang.init(rawValue:))

            if langs.allSatisfy(selectedLanguages.contains) {
                langs.forEach { selectedLanguages.remove($0) }
            } else {
                langs.forEach { selectedLanguages.insert($0) }
            }

            tableSelection.removeAll()
        }
        .task {
            previouslySelectedLanguages = selectedLanguages
        }
    }
}

//
//  ErrorLogsView.swift
//  Catalizer
//
//  Created by Roman Mirzoyan on 19.03.24.
//

import SwiftUI

struct ErrorLogsView: View {
    @Environment(\.dismiss) var dismiss

    struct LogWrapper: Identifiable {
        let id = UUID()
        let log: String
    }

    let logs: [String]

    private var logWrappers: [LogWrapper] {
        logs.map { LogWrapper(log: $0) }
    }

    var body: some View {
        VStack {
            Table(logWrappers) {
                TableColumn("Error", value: \.log)
            }
            .frame(width: 500, height: 300)

            Button("OK") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
    }
}


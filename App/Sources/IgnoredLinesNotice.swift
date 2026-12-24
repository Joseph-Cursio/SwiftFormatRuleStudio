//
//  IgnoredLinesNotice.swift
//  SwiftFormatRuleStudio
//

import SwiftUI

/// Says which `.swiftformat` lines the app leaves out, and why. Shows nothing when there are none.
struct IgnoredLinesNotice: View {
    /// How many lines are shown. A file with many would push the Config tab's panels out of
    /// the window.
    private static let shownCount = 4

    let reason: String
    let lines: [String]

    var body: some View {
        if !lines.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ignored: \(reason)")
                        .scaledFont(.caption)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(lines.prefix(Self.shownCount).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .scaledFont(.caption, design: .monospaced)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    if lines.count > Self.shownCount {
                        Text("and \(lines.count - Self.shownCount) more")
                            .scaledFont(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
        }
    }
}

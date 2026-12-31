//
//  SaveFailureNotice.swift
//  SwiftFormatRuleStudio
//

import SwiftFormatRuleStudioCore
import SwiftUI

/// Says that `.swiftformat` couldn't be saved, why, and where the changes are now. Shows nothing
/// when the last save worked, or when no change is left to save.
struct SaveFailureNotice: View {
    let config: ConfigModel

    var body: some View {
        if let error = config.lastError, config.isDirty {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Not saved: \(error)")
                        .foregroundStyle(.red)
                    Text("Your changes are in the Config tab, unsaved.")
                        .foregroundStyle(.secondary)
                }
                .scaledFont(.caption)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
    }
}

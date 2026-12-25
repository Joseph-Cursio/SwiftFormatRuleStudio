//
//  RepeatedListOption.swift
//  SwiftFormatRuleStudio
//

/// The options whose lines SwiftFormat adds up when a `.swiftformat` file repeats them. For any
/// other option, the last line counts.
///
/// They are lists whose order doesn't matter. `FormatOptionKind.list` can't tell: it has
/// `--modifier-order`, whose order does matter, and lacks `--type-marks`.
nonisolated enum RepeatedListOption {
    /// What SwiftFormat 0.62.1's `preprocessArguments` joins, less `--enable`, `--disable` and
    /// `--rules`, which aren't read as options, and the options for its command line. A test checks
    /// the list against the linked version's.
    static let names: Set<String> = [
        "acronyms", "async-capturing", "before-marks", "exclude", "lifecycle", "lint-only",
        "never-trailing", "no-space-operators", "no-wrap-operators", "non-complex-attributes",
        "non-complex-attrs", "organize-types", "preserve-acronyms", "preserve-decls",
        "preserved-property-types", "preserved-symbols", "self-required", "sorted-patterns",
        "throw-capturing", "trailing-closures", "type-marks", "unexclude", "visibility-marks",
        "xctest-symbols",
    ]

    /// The value that SwiftFormat reads in an option's lines, given the value of each.
    ///
    /// The value of a single line stays as it is. A field shows it while it is typed, so a comma
    /// at its end has to stay.
    static func value(of key: String, in values: [String]) -> String? {
        guard values.count > 1, names.contains(key) else { return values.last }
        return values
            .map { $0.hasSuffix(",") ? String($0.dropLast()) : $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ",")
    }
}

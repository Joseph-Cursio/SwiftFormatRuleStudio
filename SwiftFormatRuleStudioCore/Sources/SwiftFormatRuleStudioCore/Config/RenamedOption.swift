//
//  RenamedOption.swift
//  SwiftFormatRuleStudio
//

/// The options that SwiftFormat still accepts under an earlier name that was another word, such as
/// `--wrap-elements` for `--wrap-collections`. For a name that only lacks hyphens, see ``OptionName``.
///
/// In a file with both names, the earlier one counts, wherever its line is. Even the lines of a list
/// don't add up then. If the file has sections, that goes for each part of it on its own.
nonisolated enum RenamedOption {
    /// SwiftFormat 0.62.1's, in the order it applies them. Of the names a file has for an option, the
    /// one furthest down this list counts. A test checks them against the linked version's.
    ///
    /// SwiftFormat calls `--commas` deprecated rather than renamed, but it's the same option. The
    /// others it calls deprecated, such as `--var-attributes`, aren't the same as any one option.
    static let all: [(oldName: String, name: String)] = [
        ("commas", "trailing-commas"),
        ("empty", "void-type"),
        ("hex-literals", "hex-literal-case"),
        ("wrap-elements", "wrap-collections"),
        ("specifier-order", "modifier-order"),
        ("one-line-for-each", "single-line-for-each"),
        ("redundant-type", "property-types"),
        ("inlined-for-each", "single-line-for-each"),
        ("cond-assignment", "conditional-assignment"),
        ("stored-var-attrs", "stored-var-attributes"),
        ("computed-var-attrs", "computed-var-attributes"),
        ("complex-attrs", "complex-attributes"),
        ("non-complex-attrs", "non-complex-attributes"),
        ("preserved-symbols", "preserved-property-types"),
        ("sort-swiftui-props", "sort-swiftui-properties"),
        ("extension-length", "extension-threshold"),
    ]

    private static let nameByOldName = Dictionary(uniqueKeysWithValues: all.map { ($0.oldName, $0.name) })

    /// Values of an earlier name that the option has another word for now. `--trailing-commas`
    /// refuses these. `--void-type` doesn't, but they aren't the ones in the app's menu.
    private static let valuesByOldName = [
        "commas": ["inline": "never", "false": "never", "true": "always"],
        "empty": ["void": "Void", "tuples": "tuple"],
    ]

    /// The name and value to use now for an option that a file has as `name`.
    static func current(name: String, value: String) -> (name: String, value: String) {
        // SwiftFormat ignores a comma at the end of a value.
        let word = (value.hasSuffix(",") ? String(value.dropLast()) : value).lowercased()
        return (nameByOldName[name] ?? name, valuesByOldName[name]?[word] ?? value)
    }

    /// Those of a file's option names that don't count, as it has an earlier one for the same option.
    static func overridden(in names: Set<String>) -> Set<String> {
        var overridden: Set<String> = []
        var countingName: [String: String] = [:]
        for option in all where names.contains(option.oldName) {
            overridden.insert(countingName[option.name] ?? option.name)
            countingName[option.name] = option.oldName
        }
        return overridden
    }
}

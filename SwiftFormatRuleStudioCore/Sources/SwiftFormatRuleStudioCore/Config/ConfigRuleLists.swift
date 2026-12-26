//
//  ConfigRuleLists.swift
//  SwiftFormatRuleStudio
//

@preconcurrency import SwiftFormat

/// The rule lists of a `.swiftformat` file, or of a part of one: the names on its `--rules`,
/// `--disable`, `--enable` and `--lint-only` lines, as written.
struct ConfigRuleLists {
    /// Nothing without a `--rules` line, and empty with one that names no rule.
    private(set) var rules: [String]?
    private(set) var disabled: [String] = []
    private(set) var enabled: [String] = []
    private(set) var lintOnly: [String] = []

    init(_ lines: [SwiftFormatConfig.Line]) {
        for line in lines {
            switch line {
            case .ruleDirective(.rules, let names, _): rules = (rules ?? []) + names
            case .ruleDirective(.disable, let names, _): disabled += names
            case .ruleDirective(.enable, let names, _): enabled += names
            case .option("lint-only", let value, _): lintOnly += SwiftFormatConfig.ruleNames(in: value)
            case .option, .blank, .comment, .unknown: break
            }
        }
    }

    /// Adds the lists of a later part, as SwiftFormat's `mergeArguments` does.
    ///
    /// If that has `--rules`, the lists so far don't count. Otherwise a rule it disables is no longer
    /// enabled, and the other way round.
    mutating func merge(_ later: Self) {
        if later.rules?.isEmpty == false {
            self = later
            return
        }
        rules = rules ?? later.rules
        disabled = Self.names(disabled, without: later.enabled, exceptions: enabled) + later.disabled
        enabled = Self.names(enabled, without: later.disabled) + later.enabled
        lintOnly = Self.names(lintOnly, without: later.disabled + later.enabled) + later.lintOnly
    }

    /// Lines with these lists.
    var lines: [SwiftFormatConfig.Line] {
        var result: [SwiftFormatConfig.Line] = []
        if let rules { result.append(.makeRuleDirective(kind: .rules, rules: rules)) }
        if !disabled.isEmpty { result.append(.makeRuleDirective(kind: .disable, rules: disabled)) }
        if !enabled.isEmpty { result.append(.makeRuleDirective(kind: .enable, rules: enabled)) }
        if !lintOnly.isEmpty { result.append(.makeOption(key: "lint-only", value: lintOnly.joined(separator: ","))) }
        return result
    }

    // MARK: - Names

    /// Whether the names have `all`, which stands for every rule that isn't deprecated.
    static func hasAll(_ names: [String]) -> Bool {
        names.contains { $0.lowercased() == "all" }
    }

    private static let deprecated = Set(FormatRules.deprecated.map { $0.description.lowercased() })
    private static let everyName = FormatRules.byName.keys.filter { !deprecated.contains($0.lowercased()) }.sorted()

    /// `names` without the removed ones. `all` in `names` stands for the rules that aren't in
    /// `exceptions`, as an `--enable` overrides it in the same part.
    private static func names(
        _ names: [String], without removed: [String], exceptions: [String] = []
    ) -> [String] {
        if names.isEmpty || removed.isEmpty { return names }
        let removesAll = hasAll(removed)
        let removedKeys = Set(removed.map { $0.lowercased() })
        // What is left of `all` has to be written out.
        let exceptionKeys = Set(exceptions.map { $0.lowercased() })
        let allNames = hasAll(names)
            ? names.filter { $0.lowercased() != "all" } + everyName.filter { !exceptionKeys.contains($0.lowercased()) }
            : names
        return allNames.filter { name in
            let key = name.lowercased()
            return !removedKeys.contains(key) && (!removesAll || deprecated.contains(key))
        }
    }
}

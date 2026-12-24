import Gherkin
import SwiftFormatRuleStudioCore

/// The steps about what SwiftFormat prints about its rules and options, and the categories the app gives rules.
extension StudioSteps {
    /// What a table says for an option without a default, as an empty cell could also mean an empty one.
    private static let noDefault = "(none)"

    static func defineCatalogSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineRuleSteps(in: &registry)
        try defineRuleInfoSteps(in: &registry)
        try defineOptionSteps(in: &registry)
        try defineCategorySteps(in: &registry)
    }

    private static func defineRuleSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("swiftformat --rules prints:") { world, context in
            try await world.readRules(context.docString().content)
        }
        try registry.define("the rules are:") { world, context in
            let rows = try await world.ruleRows()
            try expectTable(context, equals: rows, known: ["rule", "by default", "marked"], what: "The rules")
        }
    }

    private static func defineRuleInfoSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("swiftformat --ruleinfo {word} prints:") { world, context in
            try await world.readRuleInfo(context.docString().content)
        }
        try registry.define("the rule is {word}, described as {string}") { world, context in
            let info = try await world.requireRuleInfo()
            try await expectEqual([info.name, info.ruleDescription], texts(context), what: "The rule and description")
        }
        try registry.define("its options are {string}") { world, context in
            let actual = try await world.requireRuleInfo().relatedOptions
            try expectEqual(actual, names(text(context)), what: "The rule's options")
        }
        try registry.define("its example is:") { world, context in
            guard let actual = try await world.requireRuleInfo().example else {
                throw StepFailure("The rule has no example.")
            }
            try expectText(actual, equals: context.docString().content, what: "The rule's example")
        }
        try registry.define("it has no example") { world, _ in
            let actual = try await world.requireRuleInfo().example
            try expect(actual == nil, "The rule has an example:\n\(actual ?? "")")
        }
        try registry.define("swiftformat --ruleinfo, for the rules {string}, prints:") { world, context in
            try await world.readDescriptions(context.docString().content, of: names(text(context)))
        }
        try registry.define("the descriptions are:") { world, context in
            let rows = try await world.descriptionRows()
            try expectTable(context, equals: rows, known: ["rule", "description"], what: "The descriptions")
        }
    }

    private static func defineOptionSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("swiftformat --options prints:") { world, context in
            try await world.readOptions(context.docString().content)
        }
        try registry.define("the options are:") { world, context in
            let rows = try await world.optionRows(noDefault: noDefault)
            let known = ["option", "kind", "values", "default", "summary"]
            try expectTable(context, equals: rows, known: known, what: "The options")
        }
    }

    private static func defineCategorySteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the rules are in the categories:") { _, context in
            let rules = try context.dataTable().rows.dropFirst().compactMap(\.first)
            let rows = rules.map { rule in
                [
                    rule,
                    FormatRuleClassifier.category(for: rule).displayName,
                    FormatRuleClassifier.curatedCategory(for: rule) == nil ? "name" : "table",
                ]
            }
            try expect(!rows.isEmpty, "The table has no rows, so it checks nothing.")
            try expectTable(context, equals: rows, known: ["rule", "category", "decided by"], what: "The categories")
        }
    }
}

extension StudioWorld {
    func requireRuleInfo() throws -> ParsedRuleInfo {
        try require(ruleInfo, from: "swiftformat --ruleinfo")
    }

    /// A row for each rule: its name, whether it is on by default, and how SwiftFormat marked it.
    func ruleRows() throws -> [[String]] {
        try require(ruleEntries, from: "swiftformat --rules").map { entry in
            let rule = FormatRule(
                name: entry.name,
                ruleDescription: "",
                isOptIn: entry.isOptIn,
                isDeprecated: entry.isDeprecated
            )
            let marks = [rule.isOptIn ? "opt-in" : nil, rule.isDeprecated ? "deprecated" : nil]
            return [rule.name, rule.isEnabled ? "on" : "off", marks.compactMap(\.self).joined(separator: ", ")]
        }
    }

    /// A row for each description, in the order of the rules' names.
    func descriptionRows() throws -> [[String]] {
        try require(ruleDescriptions, from: "swiftformat --ruleinfo")
            .sorted { $0.key < $1.key }
            .map { [$0.key, $0.value] }
    }

    /// A row for each option: its name, kind, values, default and summary, with `noDefault` for one that has none.
    func optionRows(noDefault: String) throws -> [[String]] {
        try require(options, from: "swiftformat --options").map { option in
            [
                option.name,
                option.kind.rawValue,
                option.allowedValues.joined(separator: ", "),
                option.defaultValue ?? noDefault,
                option.summary,
            ]
        }
    }
}

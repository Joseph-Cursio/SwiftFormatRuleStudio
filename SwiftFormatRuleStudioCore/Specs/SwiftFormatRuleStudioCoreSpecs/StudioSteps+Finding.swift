import Gherkin
import SwiftFormatRuleStudioCore

/// A catalog that a scenario made up, in place of the one that is read from SwiftFormat.
private struct MadeUpCatalog: CatalogLoading {
    let rules: [FormatRule]

    func loadCatalog(forceRefresh _: Bool) -> RuleCatalog {
        RuleCatalog(swiftFormatVersion: "1.0", rules: rules, options: [])
    }

    func ruleInfo(for ruleName: String) throws -> ParsedRuleInfo {
        throw StepFailure("The rule \(ruleName) is made up, so SwiftFormat has nothing to say about it.")
    }

    func enrichedRule(named ruleName: String) -> FormatRule? {
        rules.first { $0.name == ruleName }
    }
}

/// What a scenario has found about finding a rule and its example.
@MainActor
final class FindingState {
    /// What the Rules tab shows below a rule's description.
    enum Example {
        /// The rule's example, and what the rule makes of it, if anything.
        case code(changes: Bool, diff: String)
        /// A sentence, for a rule whose effect can't be seen in code.
        case note(String)
        case failure(String)
        case missing
    }

    private var rulesTab: RuleStudioModel?

    nonisolated init() {
        // Every property has a starting value.
    }

    /// Loads the rules into the Rules tab: `rules`, or those of the SwiftFormat that is built into the app if it is
    /// nil. The app keeps the latter in a file, which a scenario leaves out.
    func load(_ rules: [FormatRule]? = nil) async throws {
        let loader: any CatalogLoading = if let rules {
            MadeUpCatalog(rules: rules)
        } else {
            CatalogLoader(cli: SwiftFormatInProcessActor(), cache: nil)
        }
        let model = RuleStudioModel(loader: loader)
        await model.load()
        try expect(model.loadState == .loaded, "The rules didn't load: \(model.loadState).")
        rulesTab = model
    }

    func search(_ text: String) throws {
        try loaded().filter.searchText = text
    }

    func setAvailability(_ name: String) throws {
        guard let availability = RuleAvailability.allCases.first(where: { $0.displayName == name }) else {
            let names = RuleAvailability.allCases.map(\.displayName).joined(separator: ", ")
            throw StepFailure("The availability filter has no \"\(name)\". It has \(names).")
        }
        try loaded().filter.availability = availability
    }

    func setCategory(_ name: String) throws {
        try loaded().filter.category = name == "All categories" ? nil : Self.category(name)
    }

    static func category(_ name: String) throws -> FormatRuleCategory {
        guard let category = FormatRuleCategory.allCases.first(where: { $0.displayName == name }) else {
            throw StepFailure("There is no category \"\(name)\".")
        }
        return category
    }

    /// A row for each section of the list: its category, and its rules.
    func sections() throws -> [[String]] {
        try loaded().groupedRules.map { [$0.category.displayName, $0.rules.map(\.name).joined(separator: ", ")] }
    }

    func saysNoMatches() throws -> Bool {
        try loaded().hasNoMatches
    }

    /// The rules in the list, in its order.
    func listed() throws -> [FormatRule] {
        try loaded().groupedRules.flatMap(\.rules)
    }

    func select(_ rule: String) async throws {
        try await loaded().select(rule)
        _ = try selected()
    }

    /// The selected rule, with what SwiftFormat says about it.
    func selected() throws -> FormatRule {
        guard let rule = try loaded().selectedRuleDetail else {
            throw StepFailure("No rule is selected, or it has no details.")
        }
        return rule
    }

    /// The options on the page of `rule`, a rule with its details: those it names that SwiftFormat lists as well.
    func options(of rule: FormatRule) throws -> [FormatOption] {
        try loaded().options.filter { rule.relatedOptions.contains($0.name) }
    }

    /// What the Rules tab shows as the example of `rule`, a rule with its details, with the settings in `config`.
    func example(of rule: FormatRule, config: SwiftFormatConfig) async throws -> Example {
        if let note = CuratedLiveExample.unavailableNote(forRule: rule.name) {
            return .note(note)
        }
        guard let source = rule.liveExampleSource else { return .missing }
        let keys = try options(of: rule).map(\.key)
        let model = LivePreviewModel(cli: SwiftFormatInProcessActor(), swiftVersion: "6.0")
        model.fragmentFallback = true
        model.source = source
        model.extraArguments = config.commandLineArguments(forRule: rule.name, optionKeys: keys)
        await model.formatNow()
        if case .failed(let message) = model.state {
            return .failure(message)
        }
        return .code(changes: model.hasChanges, diff: model.diffText)
    }

    private func loaded() throws -> RuleStudioModel {
        guard let rulesTab else {
            throw StepFailure("The Rules tab has no rules yet: a Given step comes before this.")
        }
        return rulesTab
    }
}

/// The steps about finding a rule and its example.
extension StudioSteps {
    static func defineFindingSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineFindingInput(in: &registry)
        try defineFindingChecks(in: &registry)
        try defineReadingChecks(in: &registry)
    }

    private static func defineFindingInput(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("a SwiftFormat with the rules:") { world, context in
            try await world.finding.load(madeUpRules(context.dataTable()))
        }
        try registry.define("the SwiftFormat that is built into the app") { world, _ in
            try await world.finding.load()
        }
        try registry.define("{string} is typed in the search field") { world, context in
            try await world.finding.search(text(context))
        }
        try registry.define("the availability filter is set to {string}") { world, context in
            try await world.finding.setAvailability(text(context))
        }
        try registry.define("the category filter is set to {string}") { world, context in
            try await world.finding.setCategory(text(context))
        }
        try registry.define("the rule {word} is selected") { world, context in
            try await world.finding.select(text(context))
        }
    }

    private static func defineFindingChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the Rules tab lists:") { world, context in
            let rows = try await world.finding.sections()
            try expectTable(context, equals: rows, known: ["category", "rules"], what: "The Rules tab")
        }
        try registry.define("the Rules tab says that no rule matches") { world, _ in
            let sections = try await world.finding.sections()
            let saysSo = try await world.finding.saysNoMatches()
            try expect(saysSo && sections.isEmpty, "The Rules tab lists \(sections).")
        }
        try registry.define("the Rules tab lists {int} rules, each with a description") { world, context in
            let rules = try await world.finding.listed()
            let undescribed = await MainActor.run { rules.filter(\.ruleDescription.isEmpty).map(\.name) }
            try expectEqual([rules.count], numbers(context), what: "The number of rules")
            try expectEqual(undescribed, [], what: "The rules without a description")
        }
    }

    private static func defineReadingChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the rule's details are:") { world, context in
            let rows = try await world.detailRows()
            try expectTable(context, equals: rows, known: ["detail", "shown"], what: "The rule's details")
        }
        try registry.define("the rule's example changes like this:") { world, context in
            let actual = try await world.selectedExampleDiff()
            try expectText(actual, equals: context.docString().content, what: "The example's diff")
        }
        try registry.define("the example of every listed rule changes, but for:") { world, context in
            let rows = try await world.unchangedExampleRows()
            let what = "The rules whose example doesn't change"
            try expectTable(context, equals: rows, known: ["rule", "shown"], what: what)
        }
    }

    /// The rules of a table with the columns `rule` and `category`, and `marked` and `description` if they matter.
    @MainActor
    private static func madeUpRules(_ table: DataTable) throws -> [FormatRule] {
        let header = table.header ?? []
        let unknown = header.filter { !["rule", "category", "marked", "description"].contains($0) }
        try expectEqual(unknown, [], what: "The table's columns that mean nothing here")
        return try table.rows.dropFirst().map { row in
            let cells = Dictionary(zip(header, row)) { first, _ in first }
            let mark = cells["marked"] ?? ""
            try expect(["", "opt-in", "deprecated"].contains(mark), "A rule can't be marked \"\(mark)\".")
            return FormatRule(
                name: cells["rule"] ?? "",
                ruleDescription: cells["description"] ?? "",
                category: try FindingState.category(cells["category"] ?? ""),
                isOptIn: mark == "opt-in",
                isDeprecated: mark == "deprecated"
            )
        }
    }
}

extension StudioWorld {
    /// The settings that are open in the app, or none if a scenario has said nothing about a file.
    private var exampleConfig: SwiftFormatConfig {
        (try? open())?.config ?? SwiftFormatConfig()
    }

    /// A row for each thing the selected rule's page says about it.
    func detailRows() throws -> [[String]] {
        let rule = try finding.selected()
        return [
            ["name", rule.name],
            ["category", rule.category.displayName],
            ["marked", rule.isOptIn ? "opt-in" : ""],
            ["description", rule.ruleDescription],
            ["options", try finding.options(of: rule).map(\.name).joined(separator: ", ")],
        ]
    }

    /// What the selected rule makes of its example.
    func selectedExampleDiff() async throws -> String {
        let example = try await finding.example(of: finding.selected(), config: exampleConfig)
        guard case .code(_, let diff) = example else {
            throw StepFailure("The rule has no example that can be formatted: \(example).")
        }
        return diff
    }

    /// A row for each listed rule whose example doesn't change: its name, and what is shown with it, a `note` in place
    /// of the example or a `hint` above it that names an option.
    func unchangedExampleRows() async throws -> [[String]] {
        var rows: [[String]] = []
        for rule in try finding.listed() {
            try await finding.select(rule.name)
            switch try await finding.example(of: finding.selected(), config: exampleConfig) {
            case .code(changes: true, _):
                continue

            case .code:
                let hint = CuratedLiveExample.hint(forRule: rule.name) ?? ""
                rows.append([rule.name, hint.contains("--") ? "hint" : "nothing"])

            case .note(let note):
                rows.append([rule.name, note.isEmpty ? "nothing" : "note"])

            case .failure(let message):
                rows.append([rule.name, message])

            case .missing:
                rows.append([rule.name, "nothing"])
            }
        }
        return rows
    }
}

import Foundation
import Gherkin
import SwiftFormatRuleStudioCore

/// What the Tune tab shows after a scan.
struct TuneResults: Sendable {
    /// The rules that would change nothing, in order.
    var freeWins: [String] = []
    /// A row for each rule that would change something, in order: its name, files and findings.
    var review: [[String]] = []
    /// Every rule the scan tried, in order.
    var tried: [String] = []
}

/// What a scenario has found about the Tune tab. The model is the app's. What the tab's views do with it is in the App
/// target, which the specs can't reach, so the methods here make the same calls in the same order, and each says whose
/// they are.
@MainActor
final class TuneState {
    private let swiftFormat = BuiltInSwiftFormat()
    private lazy var model = TuneModel(cli: swiftFormat)
    private var catalog: RuleCatalog?
    /// The choice in the tab's Scan menu.
    private var scope = TuneScanScope.allDisabled
    private var heldScan: (hold: Hold, task: Task<Void, Never>)?

    nonisolated init() {
        // Every property has a starting value.
    }

    // MARK: - What the tab does

    /// The rules and options of the built-in SwiftFormat, or only the rules in `entries` if the scenario says what
    /// `swiftformat --rules` prints.
    func loadCatalog(entries: [ParsedRuleEntry]?) async throws {
        guard catalog == nil else { return }
        // Without a cache, as the app's is in the user's Library.
        let builtIn = try await CatalogLoader(cli: swiftFormat, cache: nil).loadCatalog(forceRefresh: true)
        let rules = entries?.map { entry in
            FormatRule(
                name: entry.name,
                ruleDescription: "",
                isOptIn: entry.isOptIn,
                isDeprecated: entry.isDeprecated
            )
        }
        catalog = RuleCatalog(
            swiftFormatVersion: builtIn.swiftFormatVersion,
            rules: rules ?? builtIn.rules,
            options: builtIn.options
        )
    }

    /// `TuneView`'s Scan menu, with its `upgradeScopes`, and what it does when the choice changes.
    func choose(_ title: String) throws {
        let current = catalog?.swiftFormatVersion ?? ""
        let scopes = [.allDisabled] + RuleHistory.anchorVersions
            .filter { RuleHistory.isUpgrade(from: $0, to: current) }
            .map { TuneScanScope.newSince(version: $0) }
        guard let choice = scopes.first(where: { $0.title == title }) else {
            throw StepFailure("The menu has no \"\(title)\". It has \(scopes.map(\.title).joined(separator: ", ")).")
        }
        guard choice != scope else { return }
        scope = choice
        model.reset()
    }

    /// `TuneView.scan()`, and its `candidateRuleNames`. The folder is that of the project that is open now.
    func scan(with config: ConfigModel) async {
        guard let catalog, let folder = config.configPath?.deletingLastPathComponent() else { return }
        model.extraArguments = config.commandLineArguments
        let candidates = scope
            .candidateRules(in: catalog, unmeasurable: config.config.unmeasurableRules) { rule in
                config.isRuleEnabled(rule.name, isOnByDefault: rule.isOnByDefault)
            }
            .map(\.name)
        await model.runScan(path: folder, candidateRuleNames: candidates)
        await model.findOptionOpportunities(allOptions: catalog.options, currentValues: config.config.options)
    }

    /// Starts a scan, and returns when it is about to try its first rule.
    func startHeldScan(with config: ConfigModel) async throws {
        let hold = Hold()
        await swiftFormat.holdUp(at: hold)
        let task = Task {
            await scan(with: config)
            hold.scanEnded()
        }
        heldScan = (hold, task)
        let isReached = await hold.isReached()
        try expect(isReached, "The scan was over before it could be held up, as it had no rule to try.")
    }

    func endHeldScan() async throws {
        guard let heldScan else {
            throw StepFailure("No scan is held up: \"When Tune starts a scan that is held up\" comes before this.")
        }
        self.heldScan = nil
        heldScan.hold.letGo()
        await heldScan.task.value
    }

    /// `RootView.openProject(at:)`, without the audit that it starts.
    func open(_ folder: URL, in config: ConfigModel) {
        config.load(from: folder.appendingPathComponent(".swiftformat"))
        model.reset()
    }

    /// `TuneResultsView.enable(_:)` for one rule, and its `enableAll(_:)` for several.
    func enable(_ rules: [String], in config: ConfigModel) throws {
        persistScanSwiftVersion(in: config)
        for rule in rules {
            config.setRuleEnabled(rule, enabled: true, isOnByDefault: isOnByDefault(rule))
        }
        try save(config)
    }

    /// `TuneResultsView.adoptRule(_:improving:)`, with what the row's Adopt button gives it.
    func adoptSuggestion(for rule: String, in config: ConfigModel) throws {
        guard let opportunity = model.optionOpportunities[rule] else {
            throw StepFailure("Tune has no suggestion for \(rule).")
        }
        persistScanSwiftVersion(in: config)
        for sweep in opportunity.sweeps {
            guard let best = sweep.bestValue else { continue }
            if best.value == sweep.defaultValue {
                config.removeOption(key: sweep.optionKey)
            } else {
                config.setOption(key: sweep.optionKey, value: best.value)
            }
        }
        config.setRuleEnabled(rule, enabled: true, isOnByDefault: isOnByDefault(rule))
        try save(config)
    }

    /// `TuneResultsView.persistScanSwiftVersion()`.
    private func persistScanSwiftVersion(in config: ConfigModel) {
        guard let version = model.swiftVersion, !version.isEmpty else { return }
        guard config.config.options["swift-version"] == nil else { return }
        config.setOption(key: "swift-version", value: version)
    }

    private func save(_ config: ConfigModel) throws {
        try expect(config.save(), "The file couldn't be saved: \(config.lastError ?? "")")
    }

    private func isOnByDefault(_ rule: String) -> Bool {
        catalog?.rule(named: rule)?.isOnByDefault ?? false
    }

    // MARK: - What the tab shows

    /// The scan's results: `TuneResultsView`'s `pendingFreeWins` and `pendingChurn`, which leave out what has been
    /// enabled since, and all the rules it tried. A scan that failed shows none.
    func results(with config: ConfigModel) throws -> TuneResults {
        switch model.state {
        case .idle, .running:
            throw StepFailure("Tune shows no results. Its state is \(model.state).")

        case .failed:
            return TuneResults()

        case .completed:
            let isPending = { (impact: RuleImpact) in
                !config.isRuleEnabled(impact.ruleID, isOnByDefault: self.isOnByDefault(impact.ruleID))
            }
            return TuneResults(
                freeWins: model.freeWins.filter(isPending).map(\.ruleID),
                review: model.churn.filter(isPending).map { impact in
                    [impact.ruleID, String(impact.fileCount), String(impact.findingCount)]
                },
                tried: model.results.map(\.ruleID)
            )
        }
    }

    /// A row for each suggestion, in the order of the rules they are shown under: the rule, the options and how many
    /// changes they leave.
    func suggestions(with config: ConfigModel) throws -> [[String]] {
        try results(with: config).review
            .compactMap { model.optionOpportunities[$0[0]] }
            .map { [$0.ruleID, $0.optionSummary, String($0.jointFindingCount)] }
    }

    /// Checks that the tab offers a scan, and shows no results.
    func expectNoResults() throws {
        let tried = model.results.map(\.ruleID).joined(separator: ", ")
        try expect(model.state == .idle, "Tune's state is \(model.state), with results for: \(tried).")
    }
}

/// The steps about the Tune tab.
extension StudioSteps {
    static func defineTuneSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineTuneScans(in: &registry)
        try defineTuneEdits(in: &registry)
        try defineTuneChecks(in: &registry)
    }

    private static func defineTuneScans(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("Tune's menu is set to {string}") { world, context in
            try await world.tune.loadCatalog(entries: world.ruleEntries)
            try await world.tune.choose(text(context))
        }
        try registry.define("Tune scans the project") { world, _ in
            try await world.tune.scan(with: world.openInTune())
        }
        try registry.define("Tune starts a scan that is held up") { world, _ in
            try await world.tune.startHeldScan(with: world.openInTune())
        }
        try registry.define("the scan that was held up ends") { world, _ in
            try await world.tune.endHeldScan()
        }
        try registry.define("the project in the folder {string} is opened instead") { world, context in
            let folder = try await world.projectOnDisk().url(of: text(context))
            try await world.tune.open(folder, in: world.opened())
        }
    }

    private static func defineTuneEdits(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("every free win is enabled") { world, _ in
            let freeWins = try await world.tuneResults().freeWins
            try await world.tune.enable(freeWins, in: world.opened())
        }
        try registry.define("the free win {word} is enabled") { world, context in
            let rule = try text(context)
            let freeWins = try await world.tuneResults().freeWins
            try expect(freeWins.contains(rule), "\(rule) isn't one of the free wins: \(freeWins).")
            try await world.tune.enable([rule], in: world.opened())
        }
        try registry.define("the suggestion for {word} is adopted") { world, context in
            try await world.tune.adoptSuggestion(for: text(context), in: world.opened())
        }
    }

    private static func defineTuneChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("Tune counts {int} free wins, {int} to review and {int} rules scanned") { world, context in
            let results = try await world.tuneResults()
            let actual = [results.freeWins.count, results.review.count, results.tried.count]
            try expectEqual(actual, numbers(context), what: "The free wins, rules to review and rules scanned")
        }
        try registry.define("the rules tried are {string}") { world, context in
            let actual = try await world.tuneResults().tried
            try expectEqual(actual, names(text(context)), what: "The rules tried")
        }
        try registry.define("the free wins are {string}") { world, context in
            let actual = try await world.tuneResults().freeWins
            try expectEqual(actual, names(text(context)), what: "The free wins")
        }
        try registry.define("the rules to review are:") { world, context in
            let rows = try await world.tuneResults().review
            try expectTable(context, equals: rows, known: ["rule", "files", "findings"], what: "The rules to review")
        }
        try registry.define("Tune suggests:") { world, context in
            let rows = try await world.tune.suggestions(with: world.opened())
            try expectTable(context, equals: rows, known: ["rule", "options", "changes left"], what: "The suggestions")
        }
        try registry.define("Tune shows no results") { world, _ in
            try await world.tune.expectNoResults()
        }
    }
}

extension StudioWorld {
    /// Opens the project, and reads the rules and options that the Tune tab needs.
    func openInTune() async throws -> ConfigModel {
        try await tune.loadCatalog(entries: ruleEntries)
        return try open()
    }

    func tuneResults() throws -> TuneResults {
        try tune.results(with: opened())
    }
}

import Foundation
import Gherkin
import GherkinTesting
import Testing

/// Runs every scenario in Specs/Features against SwiftFormatRuleStudioCore, each as a test case of its own.
@Suite("Specs: the scenarios in Specs/Features")
struct FeatureSpecs {
    /// A file that doesn't parse would otherwise run none of its scenarios, and read as passing.
    @Test("Every feature file parses")
    func everyFeatureFileParses() {
        FeatureFiles.shared.recordErrors()
    }

    /// One scenario. A `@wip` one is expected not to pass yet, and fails once it does, so the tag comes off.
    @Test("Scenario", arguments: FeatureFiles.shared.scenarios)
    func scenario(_ scenario: FeatureScenario) async throws {
        let runner = ScenarioRunner(registry: try StudioSteps.registry()) { StudioWorld() }
        scenario.record(
            await runner.run(scenario.pickle),
            addStepsTo: "Specs/SwiftFormatRuleStudioCoreSpecs/StudioSteps.swift, and the phrase to Specs/STEPS.md"
        )
    }

    /// In a `@wip` scenario, a step no definition matches would pass for the known bug, and nobody would notice.
    @Test("Every step matches one definition")
    func everyStepIsDefined() throws {
        let registry = try StudioSteps.registry()
        for scenario in FeatureFiles.shared.scenarios {
            for step in scenario.pickle.steps {
                guard case .matched = try registry.match(step) else {
                    Issue.record("\(scenario.testDescription): \(step.text)")
                    continue
                }
            }
        }
    }

    @Test("Every scenario checks something")
    func everyScenarioChecks() {
        let unchecked = FeatureFiles.shared.scenarios.map(\.pickle).filter { pickle in
            !pickle.steps.contains { $0.type == .outcome }
        }
        #expect(unchecked.map(\.name).isEmpty)
    }

    /// An open question or a known bug that nobody tracks is soon forgotten, so the comment above the tag links it.
    @Test("Every @wip and @undecided scenario links its GitHub issue")
    func everyOpenScenarioLinksItsIssue() throws {
        let link = /https:\/\/github\.com\/Joseph-Cursio\/SwiftFormatRuleStudio\/issues\/\d+/
        for scenario in FeatureFiles.shared.scenarios
        where scenario.pickle.tags.contains(where: { $0 == "@wip" || $0 == "@undecided" }) {
            let lines = try String(contentsOfFile: scenario.filePath, encoding: .utf8)
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
            let comment = lines[..<(scenario.pickle.line - 1)]
                .reversed()
                .drop { $0.hasPrefix("@") }
                .prefix { $0.hasPrefix("#") }
            #expect(comment.contains { $0.contains(link) }, "\(scenario.testDescription)")
        }
    }
}

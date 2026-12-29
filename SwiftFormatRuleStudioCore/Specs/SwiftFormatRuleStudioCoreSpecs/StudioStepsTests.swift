import Foundation
import Gherkin
import GherkinTesting
import Testing

/// The step definitions themselves. Each scenario here says something false, so the step that checks it must fail: if
/// it passed, a feature that said the same would pass too, and the documentation would be wrong unnoticed. The features
/// themselves show that each step can pass. The scenarios are in an extension per area.
@Suite("Specs: the steps")
struct StudioStepsTests {
    /// A scenario whose step must fail.
    struct FailingCase: Sendable, CustomTestStringConvertible {
        /// What is wrong with it.
        let testDescription: String
        /// Its steps, as under `Scenario:`.
        let steps: String
        /// The start of the step that must stop it.
        let failingStep: String
        /// Words the failure must hold.
        let message: String

        init(_ testDescription: String, _ steps: String, failsAt failingStep: String, saying message: String) {
            self.testDescription = testDescription
            self.steps = steps
            self.failingStep = failingStep
            self.message = message
        }
    }

    static let failing: [FailingCase] = Array([
        failingForFiles, failingForEdits, failingForCatalog, failingForAudits, failingForProjects,
        failingForSaving, failingForPreview, failingForFinding, failingForTune, failingForExport,
    ].joined())

    /// Every phrase the step definitions match.
    private static func phrases() throws -> [String] {
        try StudioSteps.registry().definitions.map(\.expression.source)
    }

    private static func run(_ steps: String) async throws -> ScenarioResult {
        let source = "Feature: F\n  Scenario: S\n" + steps
        let pickle = try #require(PickleCompiler.compile(GherkinParser.parse(source, uri: "steps.feature")).first)
        return await ScenarioRunner(registry: try StudioSteps.registry()) { StudioWorld() }.run(pickle)
    }

    @Test("A step that checks something false fails, and says what is true", arguments: failing)
    func theStepFails(_ example: FailingCase) async throws {
        let result = try await Self.run(example.steps)
        let failure = try #require(result.failure, "It passed: \(result.steps.map(\.step.text))")
        guard case .failed(let message) = failure.status else {
            Issue.record("Expected the step to fail, but it is \(failure.status).")
            return
        }
        #expect(failure.step.text.hasPrefix(example.failingStep))
        #expect(message.contains(example.message), "\(message)")
    }

    @Test("Every step that checks something has a case here that it fails")
    func everyCheckCanFail() throws {
        let checks = FeatureFiles.shared.scenarios.flatMap(\.pickle.steps).filter { $0.type == .outcome }.map(\.text)
        let unproven = try Self.phrases().filter { phrase in
            let expression = try CucumberExpression(phrase)
            return checks.contains { expression.match($0) != nil }
                && !Self.failing.contains { Self.stops($0, at: expression) }
        }
        #expect(unproven.isEmpty)
    }

    @Test("Specs/STEPS.md lists every phrase, and no other")
    func stepsAreListed() throws {
        let page = FeatureFiles.shared.directory.deletingLastPathComponent().appendingPathComponent("STEPS.md")
        let listed = try String(contentsOf: page, encoding: .utf8)
            .split(separator: "\n")
            .compactMap { $0.firstMatch(of: /^\| `(?:Given|When|Then) ([^`]+)`/) }
            .map { String($0.1) }
        #expect(try listed.sorted() == Self.phrases().sorted())
    }

    @Test("A feature uses every phrase")
    func everyPhraseIsUsed() throws {
        let steps = Set(FeatureFiles.shared.scenarios.flatMap(\.pickle.steps).map(\.text))
        let unused = try Self.phrases().filter { phrase in
            let expression = try CucumberExpression(phrase)
            return !steps.contains { expression.match($0) != nil }
        }
        #expect(unused.isEmpty)
    }

    /// Whether the step that stops `example` is one `expression` matches.
    private static func stops(_ example: FailingCase, at expression: CucumberExpression) -> Bool {
        example.steps
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .compactMap { line in line.firstIndex(of: " ").map { String(line[line.index(after: $0)...]) } }
            .contains { $0.hasPrefix(example.failingStep) && expression.match($0) != nil }
    }
}

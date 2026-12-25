//
//  TuneModelTests+SharedSweeps.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Option sweeps asked for while the same rule is still being measured.
extension TuneModelTests {
    /// Counts lints and holds them back until `open`ed. They wait suspended rather than blocking
    /// a thread, which could leave none for the test on a machine with few cores.
    private actor GatedCLI: SwiftFormatCLIProtocol {
        private let cli: MockSwiftFormatCLI
        private var isOpen = false
        private var held: [CheckedContinuation<Void, Never>] = []
        private(set) var lints = 0

        init(churn: String) {
            cli = MockSwiftFormatCLI { $0.contains("true") ? "[]" : churn }
        }

        func open() {
            isOpen = true
            held.forEach { $0.resume() }
            held.removeAll()
        }

        func lint(path: String, arguments: [String]) async throws -> LintRun {
            lints += 1
            if !isOpen { await withCheckedContinuation { held.append($0) } }
            return try await cli.lint(path: path, arguments: arguments)
        }

        func detectPath() async -> URL { await cli.detectPath() }
        func version() async throws -> String { try await cli.version() }
        func rulesOutput() async -> String { await cli.rulesOutput() }
        func ruleInfoOutput(ruleName: String) async -> String { await cli.ruleInfoOutput(ruleName: ruleName) }
        func allRuleInfoOutput() async -> String { await cli.allRuleInfoOutput() }
        func optionsOutput() async -> String { await cli.optionsOutput() }
        func format(source: String, arguments: [String]) async throws -> String {
            try await cli.format(source: source, arguments: arguments)
        }
    }

    private static let workspace = URL(fileURLWithPath: "/ws")

    private static func sweepBraces(_ model: TuneModel) async -> [OptionSweep] {
        await model.sweepOptions(
            forRule: "braces",
            path: workspace,
            allOptions: [allmanOption],
            currentValues: [:]
        )
    }

    /// Starts a sweep and returns once its first lint is held back.
    private static func startSweep(_ model: TuneModel, on cli: GatedCLI) async throws -> Task<[OptionSweep], Never> {
        let sweep = Task { await sweepBraces(model) }
        while await cli.lints == 0 { try await Task.sleep(for: .milliseconds(1)) }
        return sweep
    }

    @Test("Asking for a sweep that is still running waits for it, even when the first caller is cancelled")
    func runningSweepIsShared() async throws {
        let cli = GatedCLI(churn: Self.allmanFalseChurn)
        let model = TuneModel(cli: cli)
        let first = try await Self.startSweep(model, on: cli)
        first.cancel()
        let second = Task { await Self.sweepBraces(model) }
        try await Task.sleep(for: .milliseconds(50))
        await cli.open()

        let sweeps = await second.value
        #expect(await first.value == sweeps)
        #expect(sweeps.first?.values.map(\.findingCount).contains(0) == true)
        #expect(await cli.lints == 2) // one per value of --allman
    }

    @Test("A sweep that ends after a reset or a new scan is not kept", arguments: ["reset", "new scan"])
    func sweepFromBeforeIsDropped(change: String) async throws {
        let cli = GatedCLI(churn: Self.allmanFalseChurn)
        let model = TuneModel(cli: cli)
        let stale = try await Self.startSweep(model, on: cli)
        if change == "reset" {
            model.reset()
        } else {
            await model.runScan(path: Self.workspace, candidateRuleNames: [])
        }
        await cli.open()
        _ = await stale.value
        #expect(await cli.lints == 2)

        _ = await Self.sweepBraces(model)
        #expect(await cli.lints == 4)
    }
}

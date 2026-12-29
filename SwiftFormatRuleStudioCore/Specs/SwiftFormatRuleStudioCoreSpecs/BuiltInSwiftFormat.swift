import Foundation
import SwiftFormatRuleStudioCore

/// Where a scan stops until the scenario lets it go on, as one of a large project is still running when the user does
/// something else. Nothing here waits for a time.
struct Hold: Sendable {
    private let arrival = AsyncStream<Void>.makeStream()
    private let release = AsyncStream<Void>.makeStream()

    /// The scan has come this far, and stays until it is let go.
    func stop() async {
        arrival.continuation.yield()
        for await _ in release.stream { break }
    }

    /// The scan is over, whether it came this far or not.
    func scanEnded() {
        arrival.continuation.finish()
    }

    /// Waits until the scan is here. It is false if the scan ended without coming this far.
    func isReached() async -> Bool {
        for await _ in arrival.stream { return true }
        return false
    }

    func letGo() {
        release.continuation.finish()
    }
}

/// The SwiftFormat that is built into the app, which a scan or an audit of a real folder runs. It leaves out the one
/// thing that would reach outside the scenario, SwiftFormat's cache. A scenario can hold up its next check of a folder.
actor BuiltInSwiftFormat: SwiftFormatCLIProtocol {
    private let swiftFormat = SwiftFormatInProcessActor()
    private var hold: Hold?

    func holdUp(at hold: Hold) {
        self.hold = hold
    }

    func detectPath() async throws -> URL {
        await swiftFormat.detectPath()
    }

    func version() async throws -> String {
        try await swiftFormat.version()
    }

    func rulesOutput() async throws -> String {
        try await swiftFormat.rulesOutput()
    }

    func ruleInfoOutput(ruleName: String) async throws -> String {
        try await swiftFormat.ruleInfoOutput(ruleName: ruleName)
    }

    func allRuleInfoOutput() async throws -> String {
        try await swiftFormat.allRuleInfoOutput()
    }

    func optionsOutput() async throws -> String {
        try await swiftFormat.optionsOutput()
    }

    func format(source: String, arguments: [String]) async throws -> String {
        try await swiftFormat.format(source: source, arguments: arguments)
    }

    func lint(path: String, arguments: [String]) async throws -> LintRun {
        if let hold {
            self.hold = nil
            await hold.stop()
        }
        // SwiftFormat's cache is in the user's Library, and `swiftformat` in Terminal uses it too. It saves time, and
        // makes no difference to what is found.
        return try await swiftFormat.lint(path: path, arguments: arguments + ["--cache", "ignore"])
    }
}

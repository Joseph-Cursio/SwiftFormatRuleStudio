//
//  SwiftFormatCLIActor.swift
//  SwiftFormatRuleStudio
//

import Foundation
import LintStudioCore

/// Runs a `swiftformat` invocation with the given arguments, returning
/// `(stdout, stderr)`. Injected in tests to return canned fixtures.
public typealias SwiftFormatCommandRunner = @Sendable ([String]) async throws -> (Data, Data)

/// Checks whether a file exists at a path. Injected in tests.
public typealias SwiftFormatFileExists = @Sendable (String) async -> Bool

/// The result of a `swiftformat --lint` run: its findings, plus SwiftFormat's human
/// run summary, which carries the `N/M files require formatting` counts.
nonisolated public struct LintRun: Sendable, Equatable {
    /// The findings, as the JSON array `--reporter json` would write. A backend makes it
    /// from the printed findings instead: see `LintTranscript`.
    public let reporterOutput: String
    /// The rest of stderr — the run summary line(s).
    public let summary: String

    public init(reporterOutput: String, summary: String) {
        self.reporterOutput = reporterOutput
        self.summary = summary
    }
}

/// The CLI operations the app needs from `swiftformat`.
nonisolated public protocol SwiftFormatCLIProtocol: Sendable {
    /// Locates the `swiftformat` binary, throwing `.notFound` if absent.
    func detectPath() async throws -> URL
    /// Returns the installed SwiftFormat version, e.g. `"0.61.1"`.
    func version() async throws -> String
    /// Raw stdout of `swiftformat --rules`.
    func rulesOutput() async throws -> String
    /// Raw stdout of `swiftformat --ruleinfo <ruleName>`.
    func ruleInfoOutput(ruleName: String) async throws -> String
    /// Raw stdout of `swiftformat --ruleinfo` (no rule) — every rule's info in one
    /// call, used to populate all descriptions cheaply at catalog load.
    func allRuleInfoOutput() async throws -> String
    /// Raw stdout of `swiftformat --options`.
    func optionsOutput() async throws -> String
    /// Formats `source` by piping it through `swiftformat <arguments>` (where
    /// `arguments` should begin with `stdin`), returning the formatted result.
    func format(source: String, arguments: [String]) async throws -> String
    /// Runs `swiftformat <path> <arguments>` (for `--lint`), returning the findings as
    /// JSON, and the run summary. It needs no `--reporter`, and ignores one: SwiftFormat's
    /// reporters lose findings, or crash, on a folder.
    ///
    /// `path` is the full path of a folder. A relative `--exclude` means what it does in that
    /// folder's `.swiftformat`: see `LintFolder`.
    func lint(path: String, arguments: [String]) async throws -> LintRun
}

/// Errors surfaced while invoking the SwiftFormat CLI.
public enum SwiftFormatError: LocalizedError, Sendable, Equatable {
    case notFound
    case executionFailed(message: String)
    case timedOut(seconds: UInt64)

    public var errorDescription: String? {
        switch self {
        case .notFound:
            return """
            SwiftFormat not found. Install it with one of:

            • Homebrew: brew install swiftformat
            • Mint: mint install nicklockwood/SwiftFormat
            • Direct download: https://github.com/nicklockwood/SwiftFormat/releases

            After installing, restart SwiftFormat Rule Studio.
            """

        case .executionFailed(let message):
            return "SwiftFormat execution failed: \(message)"

        case .timedOut(let seconds):
            return "SwiftFormat command timed out after \(seconds) seconds."
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .notFound:
            return "Install SwiftFormat with Homebrew: brew install swiftformat"

        default:
            return nil
        }
    }
}

/// Executes `swiftformat` CLI commands.
///
/// A thin wrapper over `LintStudioCore.CLIToolActor`: the shared actor owns the
/// path-detection / run / capture / timeout mechanics and the SwiftLint-modeled
/// exit-code policy, while this type keeps the SwiftFormat-specific argument
/// building, stdout selection, and `SwiftFormatError` surface. SwiftFormat's
/// `--lint` mode exits `1` when it finds issues, so `successExitCodes` is
/// `[0, 1]` rather than the SwiftLint default.
public actor SwiftFormatCLIActor: SwiftFormatCLIProtocol {
    private let tool: CLIToolActor

    /// - Parameter searchPaths: where to look for the binary, or `nil` for where Homebrew and
    ///   the system install it.
    public init(
        searchPaths: [String]? = nil,
        commandRunner: SwiftFormatCommandRunner? = nil,
        fileExists: SwiftFormatFileExists? = nil,
        timeoutSeconds: UInt64 = 30
    ) {
        // Bridge the app-local seams to CLIToolActor's. The injected runner has
        // no stdin/exit-code channel, so treat its output as a successful run.
        var bridgedRunner: CLIToolCommandRunner?
        if let commandRunner {
            bridgedRunner = { arguments, _ in
                let (stdout, stderr) = try await commandRunner(arguments)
                return (stdout, stderr, 0)
            }
        }
        self.tool = CLIToolActor(
            toolName: "swiftformat",
            searchPaths: searchPaths,
            installMessage: SwiftFormatError.notFound.errorDescription,
            timeoutSeconds: timeoutSeconds,
            successExitCodes: [0, 1],
            fileExists: fileExists,
            commandRunner: bridgedRunner
        )
    }

    // MARK: - SwiftFormatCLIProtocol

    public func detectPath() async throws -> URL {
        try await mapping { try await tool.detectPath() }
    }

    public func version() async throws -> String {
        try await run(["--version"]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func rulesOutput() async throws -> String {
        try await run(["--rules"])
    }

    public func ruleInfoOutput(ruleName: String) async throws -> String {
        try await run(["--ruleinfo", ruleName])
    }

    public func allRuleInfoOutput() async throws -> String {
        try await run(["--ruleinfo"])
    }

    public func optionsOutput() async throws -> String {
        try await run(["--options"])
    }

    public func format(source: String, arguments: [String]) async throws -> String {
        try await mapping {
            try await tool.run(arguments: arguments, stdin: Data(source.utf8)).stdoutString
        }
    }

    public func lint(path: String, arguments: [String]) async throws -> LintRun {
        do {
            let folder = LintFolder(path: path, arguments: arguments)
            let result = try await mapping {
                try await tool.run(
                    arguments: LintTranscript.arguments(path: path, folder.arguments),
                    workingDirectory: folder.workingDirectory.map { URL(fileURLWithPath: $0, isDirectory: true) }
                )
            }
            return try LintTranscript.lintRun(from: result.stderrString)
        } catch let error as SwiftFormatError {
            throw LintTranscript.withoutFindings(error)
        }
    }

    // MARK: - Execution

    /// Runs `swiftformat <arguments>` and returns stdout. `--rules`,
    /// `--ruleinfo`, and `--options` all write their payload to stdout (stderr
    /// carries only blank lines / warnings).
    private func run(_ arguments: [String]) async throws -> String {
        try await mapping { try await tool.run(arguments: arguments).stdoutString }
    }

    /// Translates `CLIToolError` into the `SwiftFormatError` surface callers
    /// (and existing tests) expect.
    private func mapping<T>(_ body: () async throws -> T) async throws -> T {
        do {
            return try await body()
        } catch let error as CLIToolError {
            switch error {
            case .notFound:
                throw SwiftFormatError.notFound

            case .timedOut(_, let seconds):
                throw SwiftFormatError.timedOut(seconds: seconds)

            case .executionFailed(let message):
                throw SwiftFormatError.executionFailed(message: message)
            }
        }
    }
}

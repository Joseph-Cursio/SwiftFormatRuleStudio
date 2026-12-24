//
//  LintTranscript.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// One entry of the report, with the keys of SwiftFormat's own.
nonisolated private struct ReportEntry: Encodable {
    let file: String
    let line: Int
    let reason: String
    let ruleID: String

    enum CodingKeys: String, CodingKey {
        case file
        case line
        case reason
        case ruleID = "rule_id"
    }
}

/// Lints a path without SwiftFormat's JSON reporter, which isn't safe to use on a folder.
///
/// SwiftFormat lints files on several threads, and `JSONReporter`, like its other reporters
/// that write a report, appends to an array that nothing locks. On a folder of many small
/// files a run could lose findings without saying so, or crash, and in-process that is the
/// app (measured with 0.62.1; its development branch was the same in December 2026).
///
/// With no `--reporter`, SwiftFormat prints each finding as a line on stderr instead:
///
///     /project/A.swift:7:1: error: (semicolons) Remove semicolons.
///
/// Printing goes through `CLI.print`, which the tool serializes and so does
/// ``SwiftFormatInProcessActor``. The lines hold all that the JSON does, so a backend runs
/// with ``arguments(path:_:)`` and turns what it printed into the same JSON.
///
/// `--verbose` avoids the race too, but by linting one file at a time: scans took several
/// times as long, and the Tune tab runs one for every rule that is off.
///
/// A path with a line break in it is cut to what follows the break.
nonisolated enum LintTranscript {
    /// The options that would bring the race back, or hide or relabel the printed findings.
    private static let droppedOptions: Set<String> = ["--reporter", "--report", "--quiet", "--lenient"]

    /// What stands between a finding's line number and its rule. The column is always 1.
    private static let marker = ":1: error: ("

    /// `arguments` for a lint of `path`, less the options that would keep its findings from
    /// being printed. A `.swiftformat` file can hold those too, not only a caller's own.
    static func arguments(path: String, _ arguments: [String]) -> [String] {
        var result = [path]
        var isDropping = false
        for argument in arguments {
            if argument.hasPrefix("--") {
                isDropping = droppedOptions.contains(argument.lowercased())
            }
            if !isDropping {
                result.append(argument)
            }
        }
        return result
    }

    /// The run whose stderr is `transcript`: its findings as JSON, and the other lines as the
    /// summary.
    ///
    /// Throws if SwiftFormat says that files require formatting, and printed lines that start
    /// with a path but can't be read as findings, as a later version might. Without that the
    /// audit would call the project already formatted. (The Tune tab hides any error.) The
    /// count alone proves nothing: SwiftFormat 0.62.1 also counts files it has no finding for,
    /// such as every file in a folder named `stdout`.
    static func lintRun(from transcript: String) throws -> LintRun {
        let (entries, summary) = split(transcript)
        if entries.isEmpty,
           let match = summary.firstMatch(of: /(\d+)\/\d+ files? require/),
           let count = Int(match.output.1), count > 0,
           summary.split(separator: "\n").contains(where: { $0.hasPrefix("/") }) {
            throw SwiftFormatError.executionFailed(
                message: "\(match.output.0) formatting, but its findings couldn't be read."
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        // JSONEncoder writes UTF-8, so this never uses the empty report.
        let report = String(bytes: try encoder.encode(entries), encoding: .utf8) ?? "[]"
        return LintRun(reporterOutput: report, summary: summary)
    }

    /// `error` without the findings SwiftFormat printed before it failed, so that its message
    /// is the reason and not a list of every finding in the project.
    static func withoutFindings(_ error: SwiftFormatError) -> SwiftFormatError {
        guard case .executionFailed(let message) = error else { return error }
        return .executionFailed(message: split(message).summary)
    }

    /// The findings among `transcript`'s lines, and the rest of them.
    private static func split(_ transcript: String) -> (entries: [ReportEntry], summary: String) {
        var entries: [ReportEntry] = []
        var others: [Substring] = []
        for line in transcript.split(separator: "\n", omittingEmptySubsequences: false) {
            if let entry = entry(in: line) {
                entries.append(entry)
            } else {
                others.append(line)
            }
        }
        return (entries, others.joined(separator: "\n"))
    }

    /// The finding `line` states, or nil if it is another message.
    private static func entry(in line: Substring) -> ReportEntry? {
        // The last marker, as a path could hold one and a rule's description doesn't.
        guard let separator = line.range(of: marker, options: .backwards) else { return nil }
        let position = line[..<separator.lowerBound]
        let finding = line[separator.upperBound...]
        guard let colon = position.lastIndex(of: ":"),
              let number = Int(position[position.index(after: colon)...]),
              let end = finding.range(of: ") ") else {
            return nil
        }
        return ReportEntry(
            file: String(position[..<colon]),
            line: number,
            reason: String(finding[end.upperBound...]),
            ruleID: String(finding[..<end.lowerBound])
        )
    }
}

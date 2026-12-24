//
//  LintTranscriptTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import Testing

@Suite("LintTranscript")
struct LintTranscriptTests {
    @Test("Findings become the JSON the reporter would write, and the other lines the summary")
    func splitsFindingsFromSummary() throws {
        let run = try LintTranscript.lintRun(from: """
        Running SwiftFormat...
        (lint mode - no files will be changed.)
        /p/A.swift:7:1: error: (semicolons) Remove semicolons.
        warning: No Swift version was specified.
        /p/Sub Folder/B:2.swift:12:1: error: (fileHeader) Use "x" (or \\y): see a/b.
        SwiftFormat completed in 0.04s.
        Source input did not pass lint check.
        2/3 files require formatting.

        """)
        #expect(LintReportParser.parse(run.reporterOutput) == [
            LintFinding(filePath: "/p/A.swift", line: 7, ruleID: "semicolons", reason: "Remove semicolons."),
            LintFinding(
                filePath: "/p/Sub Folder/B:2.swift",
                line: 12,
                ruleID: "fileHeader",
                reason: "Use \"x\" (or \\y): see a/b."
            ),
        ])
        #expect(run.summary == """
        Running SwiftFormat...
        (lint mode - no files will be changed.)
        warning: No Swift version was specified.
        SwiftFormat completed in 0.04s.
        Source input did not pass lint check.
        2/3 files require formatting.

        """)
    }

    @Test("A path that looks like a finding is still a path")
    func pathWithMarker() throws {
        let path = "/p/A:3:1: error: (x) y/B.swift"
        let run = try LintTranscript.lintRun(from: "\(path):4:1: error: (indent) Indent code.")
        #expect(LintReportParser.parse(run.reporterOutput) == [
            LintFinding(filePath: path, line: 4, ruleID: "indent", reason: "Indent code."),
        ])
    }

    @Test("Other errors aren't findings", arguments: [
        "error: Unexpected end of file at 2:1 in /p/A.swift.",
        "/p/A.swift:x:1: error: (indent) Indent code.",
        "/p/A.swift:4:1: error: (indent",
        "A:1: error: (indent) Indent code.",
    ])
    func otherErrors(_ line: String) throws {
        let run = try LintTranscript.lintRun(from: line)
        #expect(run == LintRun(reporterOutput: "[]", summary: line))
    }

    @Test("A project with nothing to change has an empty report")
    func clean() throws {
        let run = try LintTranscript.lintRun(from: "0/3 files require formatting.\n")
        #expect(run == LintRun(reporterOutput: "[]", summary: "0/3 files require formatting.\n"))
    }

    @Test("Files that require formatting without a finding are an error, not a clean project")
    func unreadableFindings() {
        #expect(throws: SwiftFormatError.executionFailed(
            message: "2/3 files require formatting, but its findings couldn't be read."
        )) {
            try LintTranscript.lintRun(from: "/p/A.swift, line 7: indent\n2/3 files require formatting.\n")
        }
    }

    @Test("Files that SwiftFormat counts but has no finding for aren't an error")
    func countedWithoutFindings() throws {
        let transcript = "Running SwiftFormat...\n1/2 files require formatting.\n"
        let run = try LintTranscript.lintRun(from: transcript)
        #expect(run == LintRun(reporterOutput: "[]", summary: transcript))
    }

    @Test("The rule's name ends at the first parenthesis, whatever its description holds")
    func reasonWithParentheses() throws {
        let reason = "Prefer `contains` over `first(where:) != nil`, and `range(of:) != nil`."
        let run = try LintTranscript.lintRun(from: "/p/A.swift:7:1: error: (preferContains) \(reason)")
        #expect(LintReportParser.parse(run.reporterOutput) == [
            LintFinding(filePath: "/p/A.swift", line: 7, ruleID: "preferContains", reason: reason),
        ])
    }

    @Test("Options that keep findings from being printed are dropped, with their values")
    func dropsReporterOptions() {
        let arguments = LintTranscript.arguments(path: "/p", [
            "--lint", "--reporter", "json", "--indent", "2", "--quiet", "--Report", "/p/out.json",
            "--lenient", "--header", "--rules", "indent,braces",
        ])
        #expect(arguments == ["/p", "--lint", "--indent", "2", "--header", "--rules", "indent,braces"])
    }

    @Test("An error's message leaves out the findings printed before it")
    func errorWithoutFindings() {
        let error = LintTranscript.withoutFindings(.executionFailed(message: """
        Running SwiftFormat...
        /p/A.swift:7:1: error: (semicolons) Remove semicolons.
        error: Unexpected end of file at 2:1 in /p/B.swift.
        """))
        #expect(error == .executionFailed(message: """
        Running SwiftFormat...
        error: Unexpected end of file at 2:1 in /p/B.swift.
        """))
        #expect(LintTranscript.withoutFindings(.notFound) == .notFound)
    }
}

//
//  ConcurrentLintTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import Testing

/// SwiftFormat lints a folder's files on several threads, and its JSON reporter collects their
/// findings in an array without a lock: a scan could lose findings, or crash the app. These run
/// real scans of a folder made to provoke that, many small files that each have one finding.
///
/// Without the fix the first test doesn't just fail: it usually crashes the test process.
@Suite("Linting many files at once")
struct ConcurrentLintTests {
    private static let fileCount = 200

    /// A folder of `fileCount` files, each with one semicolon to remove.
    private static func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSConcurrentLint-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for index in 0..<fileCount {
            try "struct Foo {\n    let a = 1;\n}\n".write(
                to: folder.appendingPathComponent("File\(index).swift"),
                atomically: true,
                encoding: .utf8
            )
        }
        return folder
    }

    @MainActor
    @Test("Every audit of a folder finds every file's finding")
    func auditsLoseNothing() async throws {
        let folder = try Self.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }

        let model = ImpactModel(cli: SwiftFormatInProcessActor())
        model.extraArguments = ["--rules", "semicolons", "--cache", "ignore"]
        for _ in 0..<10 {
            await model.runScan(path: folder)
            let report = try #require(model.report, "\(model.state)")
            #expect(report.totalFindings == Self.fileCount)
            #expect(report.filesAffected == Self.fileCount)
            #expect(report.filesChecked == Self.fileCount)
        }
    }

    @Test("Options in the project's file can't bring the reporter back, or hide the findings", arguments: [
        ["--reporter", "json"], ["--reporter", "xml"], ["--quiet"], ["--lenient"],
    ])
    func ignoresReporterOptions(_ options: [String]) async throws {
        let folder = try Self.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }

        let run = try await SwiftFormatInProcessActor().lint(
            path: folder.path,
            arguments: ["--lint", "--rules", "semicolons", "--cache", "ignore"] + options
        )
        #expect(LintReportParser.parse(run.reporterOutput).count == Self.fileCount)
    }

    @Test("When a file can't be parsed, the error names it and leaves out the others' findings")
    func failsWithTheReason() async throws {
        let folder = try Self.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try "func broken() {\n".write(
            to: folder.appendingPathComponent("Broken.swift"),
            atomically: true,
            encoding: .utf8
        )

        let error = await #expect(throws: SwiftFormatError.self) {
            try await SwiftFormatInProcessActor().lint(
                path: folder.path,
                arguments: ["--lint", "--rules", "semicolons", "--cache", "ignore"]
            )
        }
        let message = try #require(error?.errorDescription)
        #expect(message.contains("Broken.swift"))
        #expect(message.contains("(semicolons)") == false)
    }

    /// SwiftFormat counts every file in such a folder as one to format, even a clean one.
    @MainActor
    @Test("A clean file in a folder named stdout doesn't fail the audit")
    func auditsFolderNamedStdout() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSConcurrentLint-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let nested = folder.appendingPathComponent("stdout")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try "let a = 1\n".write(
            to: nested.appendingPathComponent("A.swift"),
            atomically: true,
            encoding: .utf8
        )

        let model = ImpactModel(cli: SwiftFormatInProcessActor())
        model.extraArguments = ["--cache", "ignore"]
        await model.runScan(path: folder)
        #expect(model.state == .completed)
        #expect(model.report?.totalFindings == 0)
    }
}

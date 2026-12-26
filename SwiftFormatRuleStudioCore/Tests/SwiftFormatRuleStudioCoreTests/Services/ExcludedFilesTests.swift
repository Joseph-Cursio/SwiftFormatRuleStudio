//
//  ExcludedFilesTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import Testing

/// The scans leave out the files that a project's `.swiftformat` excludes.
@Suite("Excluded files")
@MainActor
struct ExcludedFilesTests {
    /// Makes a project in the temporary folder, whose files all have a semicolon to remove.
    private func makeProject(config: String, suffix: String = "") throws -> URL {
        let project = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSExclude-\(UUID().uuidString)\(suffix)", isDirectory: true)
        for name in ["Sources/A.swift", "Sources/Made/B.swift", "Tests/A.swift", "Pods/Pod/C.swift"] {
            let file = project.appendingPathComponent(name)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try "let one = 1;\n".write(to: file, atomically: true, encoding: .utf8)
        }
        try config.write(to: project.appendingPathComponent(".swiftformat"), atomically: true, encoding: .utf8)
        return project
    }

    /// Audits a project the way the app does when it opens one.
    private func audit(
        _ project: URL,
        cli: any SwiftFormatCLIProtocol = SwiftFormatInProcessActor(workingDirectory: "/")
    ) async -> ImpactModel {
        let config = ConfigModel()
        config.load(from: project.appendingPathComponent(".swiftformat"))
        let model = ImpactModel(cli: cli)
        model.extraArguments = config.commandLineArguments
        await model.runScan(path: project)
        return model
    }

    @Test("The audit checks the files that SwiftFormat checks", arguments: [
        ("--exclude Tests", 3),
        ("--exclude Tests,Pods", 2),
        ("--exclude Tests\n--exclude Pods", 2),
        ("--exclude Tests/A.swift", 3),
        ("--exclude ./Tests/", 3),
        ("--exclude */A.swift", 2),
        ("--exclude **/Made", 3),
        ("--exclude {Tests,Pods}/**", 2),
        ("--exclude Sources\n--unexclude Sources/Made", 2), // it doesn't look in an excluded folder
        ("--exclude **/*.swift\n--unexclude Tests/A.swift", 1),
        ("--exclude Missing", 4),
        ("--indent 4", 4),
    ])
    func auditsWhatSwiftFormatChecks(config: String, count: Int) async throws {
        let project = try makeProject(config: config)
        // SwiftFormat keeps what it read in a folder, so its own run needs another one.
        let other = try makeProject(config: config)
        defer {
            try? FileManager.default.removeItem(at: project)
            try? FileManager.default.removeItem(at: other)
        }

        let report = try #require(await audit(project).report)
        #expect(report.filesChecked == count)
        #expect(report.filesAffected == count)

        // With no `--config`, SwiftFormat reads the project's own file.
        let own = try await SwiftFormatInProcessActor(workingDirectory: "/")
            .lint(path: other.path, arguments: ["--lint", "--swift-version", "5.10"])
        #expect(own.summary.contains("\(count)/\(count) files require formatting"))
    }

    @Test("An excluded file that SwiftFormat can't read doesn't fail the audit")
    func excludedFileWithSyntaxError() async throws {
        let project = try makeProject(config: "--exclude Pods")
        defer { try? FileManager.default.removeItem(at: project) }
        try "func (((\n".write(
            to: project.appendingPathComponent("Pods/Pod/C.swift"), atomically: true, encoding: .utf8
        )

        let model = await audit(project)
        #expect(model.state == .completed)
        #expect(model.report?.filesChecked == 3)
    }

    @Test("A project reached through a symbolic link keeps its excludes")
    func projectBehindLink() async throws {
        let project = try makeProject(config: "--exclude Tests")
        let link = project.deletingLastPathComponent().appendingPathComponent("SFRSLink-\(UUID().uuidString)")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: project.deletingLastPathComponent())
        defer {
            try? FileManager.default.removeItem(at: project)
            try? FileManager.default.removeItem(at: link)
        }

        let model = await audit(link.appendingPathComponent(project.lastPathComponent))
        #expect(model.report?.filesChecked == 3)
    }

    /// SwiftFormat itself crashes in some of these folders, or excludes nothing. With a `.swift-version`
    /// file, it reads the patterns a second time.
    @Test("A project whose name means something in a pattern keeps its excludes", arguments: [
        "[2025-12] App", "App [old]", "a[b", "a*b?", "$^ [x] a}b", "[2025] Client (iOS)", "[x] a\\b|c", "<<<a}b",
        "[x]é [\u{301}y", "[2025] (a) (b) (c) (d) (e) (f) (g) (h) (i) (j) (k) (l) (m) (n) (o) (p) (q) (r) (s)",
    ], [nil, "5.10"])
    func projectNamedLikePattern(name: String, swiftVersion: String?) async throws {
        for (config, count) in [
            ("--exclude Tests", 3), ("--exclude **/Made", 3), ("--exclude Tests, Missing\n--exclude Po*,", 2),
            ("--exclude **/*.swift\n--unexclude Tests/A.swift", 1), ("--indent 2", 4),
            // Not supported in such a folder, but it mustn't crash the app.
            ("--exclude a}b,Tests", 4), ("--exclude Tests,[a-z]x", 4),
        ] {
            let project = try makeProject(config: config, suffix: name)
            defer { try? FileManager.default.removeItem(at: project) }
            try swiftVersion?.write(
                to: project.appendingPathComponent(".swift-version"), atomically: true, encoding: .utf8
            )
            let model = await audit(project)
            #expect(model.report?.filesChecked == count, "\(config), \(model.state)")
        }
    }

    @Test("Runs in the folder, or makes the patterns absolute if its name means something in one")
    func lintFolder() {
        let arguments = ["--exclude", "Tests,/a/b", "--indent", "2"]
        let plain = LintFolder(path: "/p/My (iOS) App", arguments: arguments)
        #expect(plain.workingDirectory == "/p/My (iOS) App")
        #expect(plain.arguments == arguments)

        let special = LintFolder(path: "/p/[2025] (iOS)/App", arguments: arguments)
        #expect(special.workingDirectory == nil)
        #expect(special.arguments == ["--exclude", "/p/*/App/Tests,/a/b", "--indent", "2"])
        #expect(LintFolder(path: "/p/[x]", arguments: ["--unexclude", "Te?ts, My_Pods,"]).arguments
            == ["--unexclude", "/p/*/Te?ts,/p/*/My_Pods"])

        for unusual in [["--exclude", "Tests", "--unexclude", "{a,b}"], ["--header", "--exclude", "--indent", "2"]] {
            #expect(LintFolder(path: "/p/[x]", arguments: unusual).arguments == unusual)
        }
    }

    @Test("The arguments for one file leave out what to exclude")
    func argumentsForOneFile() {
        #expect(["--exclude", "--tests", "--indent", "2", "--unexclude", "a"].forOneFile == ["--indent", "2"])
        #expect(["--header", "", "--exclude"].forOneFile == ["--header", ""])
        #expect(["--header", "--exclude", "--indent", "2"].forOneFile == ["--header", "--exclude", "--indent", "2"])
    }

    @Test("The diff of a file that the audit lists shows its change", arguments: [
        "--exclude *\n--unexclude Sources", "--exclude **/T\n--exclude **/tmp", "--exclude Tests",
    ])
    func diffOfListedFile(config: String) async throws {
        let project = try makeProject(config: config)
        defer { try? FileManager.default.removeItem(at: project) }
        let model = await audit(project)
        let file = try #require(model.report?.ruleImpacts.first?.files.first?.filePath)

        let diff = await model.ruleDiff(ruleID: "semicolons", filePath: file)
        #expect(diff.contains { $0.change != .unchanged })

        let preview = LivePreviewModel(cli: SwiftFormatInProcessActor(workingDirectory: "/"), source: "let one = 1;\n")
        preview.stdinPath = file
        preview.extraArguments = model.extraArguments
        await preview.formatNow()
        #expect(preview.hasChanges)
    }

    @Test("The Tune scan leaves out excluded files")
    func tuneScan() async throws {
        let project = try makeProject(config: "--exclude Tests,Pods")
        defer { try? FileManager.default.removeItem(at: project) }
        let config = ConfigModel()
        config.load(from: project.appendingPathComponent(".swiftformat"))
        let model = TuneModel(cli: SwiftFormatInProcessActor(workingDirectory: "/"))
        model.extraArguments = config.commandLineArguments

        await model.runScan(path: project, candidateRuleNames: ["semicolons"])
        #expect(model.results.map(\.fileCount) == [2])
    }

    @Test("The command-line backend runs in the project's folder, or passes absolute patterns", arguments: [
        ("", true), (" [x] App", false),
    ])
    func commandLineWorkingDirectory(suffix: String, runsInFolder: Bool) async throws {
        let project = try makeProject(config: "", suffix: suffix)
        defer { try? FileManager.default.removeItem(at: project) }
        let tool = project.appendingPathComponent("swiftformat")
        try "#!/bin/sh\necho \"folder: $(pwd -P)\" \"$@\" >&2\n".write(to: tool, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tool.path)

        let run = try await SwiftFormatCLIActor(searchPaths: [tool.path])
            .lint(path: project.path, arguments: ["--exclude", "Tests"])
        let folder = try #require(run.summary.split(separator: " /").dropFirst().first)
        #expect(folder.hasSuffix(project.lastPathComponent) == runsInFolder)
        #expect(run.summary.contains("--exclude Tests") == runsInFolder)
        #expect(run.summary.contains("/*/Tests") == !runsInFolder)
    }

    @Test("The command-line backend leaves out excluded files too")
    func commandLineBackend() async throws {
        let cli = SwiftFormatCLIActor()
        guard (try? await cli.detectPath()) != nil else { return } // not installed; skip
        let project = try makeProject(config: "--exclude Tests")
        defer { try? FileManager.default.removeItem(at: project) }

        #expect(await audit(project, cli: cli).report?.filesChecked == 3)
    }
}

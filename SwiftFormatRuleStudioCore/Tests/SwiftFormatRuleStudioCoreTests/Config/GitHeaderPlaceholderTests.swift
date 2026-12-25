//
//  GitHeaderPlaceholderTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import Testing

@Suite("GitHeaderPlaceholder")
struct GitHeaderPlaceholderTests {
    /// Fails when the linked SwiftFormat runs `git` for a placeholder that the list lacks.
    @Test("The list is the placeholders that SwiftFormat needs git for")
    func listMatchesSwiftFormat() {
        let needGit = ReplacementKey.allCases.map(\.placeholder)
            .filter { FileHeaderMode(rawValue: "By \($0).")?.needsGitInfo == true }
        #expect(Set(needGit) == Set(GitHeaderPlaceholder.all))
    }

    @Test("Lines with one leave headers alone and are listed, whichever option they are written after")
    func listsLines() {
        let text = "--indent --header\n--nonsense {author}\n--HEADER By {created}\n--header {year}\n--output {author}"
        let config = SwiftFormatConfig.parse(text)
        #expect(config.gitHeaderLines == ["--nonsense {author}", "--HEADER By {created}"])
        #expect(config.commandLineOnlyLines == ["--output {author}"])
        #expect(config.commandLineArguments == [
            "--indent", "--header", "--header", "ignore", "--header", "ignore", "--header", "{year}",
        ])
        #expect(config.unmeasurableRules == ["fileHeader"])
        #expect(config.serialized() == text)
    }

    @Test("Lines that can't be a header with one are passed on", arguments: [
        ["--header", "{Author}"], ["--header", "{file} {year}"], ["--exclude", "Templates/{author}"],
        ["--Unexclude", "{author}"], ["--disable", "{author}"],
    ])
    func passesOthers(_ arguments: [String]) {
        let config = SwiftFormatConfig.parse(arguments.joined(separator: " "))
        #expect(config.commandLineArguments == [arguments[0].lowercased(), arguments[1]])
        #expect(config.gitHeaderLines.isEmpty)
        #expect(config.unmeasurableRules.isEmpty)
    }

    @Test("The rule's example leaves headers alone too")
    func argumentsForRule() {
        let config = SwiftFormatConfig.parse("--header {author}")
        #expect(config.commandLineArguments(forRule: "fileHeader", optionKeys: ["header"])
            == ["--rules", "fileHeader", "--header", "ignore"])
    }

    @MainActor
    @Test("The audit finds everything else, whatever an earlier header line says", arguments: [
        "--header {author}", "--header {author.name} {created.year}", "--header strip\n--header {author}",
        "--header {year}\n--header {created}",
    ])
    func audits(_ text: String) async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSGitHeader-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("A.swift")
        try "// Old header\n\nlet a = 1;\n".write(to: file, atomically: true, encoding: .utf8)

        let impact = ImpactModel(cli: SwiftFormatInProcessActor())
        impact.extraArguments = SwiftFormatConfig.parse(text).commandLineArguments
        await impact.runScan(path: folder)
        #expect(impact.state == .completed)
        #expect(impact.report?.ruleImpacts.map(\.ruleID) == ["semicolons"])
    }
}

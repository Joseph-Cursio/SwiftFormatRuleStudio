//
//  CommandLineOnlyOptionTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import Testing

@Suite("CommandLineOnlyOption")
struct CommandLineOnlyOptionTests {
    /// Fails when the linked SwiftFormat has an option for its command line that the list lacks.
    @Test("The list is the options that SwiftFormat takes on its command line and not in a file")
    func listMatchesSwiftFormat() {
        #expect(Set(commandLineArguments).subtracting(optionsArguments) == CommandLineOnlyOption.names)
    }

    @Test("Every option the app offers is passed on")
    func offeredOptionsPass() async throws {
        let options = OptionsParser.parse(try await SwiftFormatInProcessActor().optionsOutput())
        #expect(options.count > 50)
        #expect(options.contains { CommandLineOnlyOption.matches("--\($0.key)") } == false)
    }

    @Test("Matches the way SwiftFormat does", arguments: [
        "--output", "--OutPut", "--dry-run", "--dryrun", "--DryRun", "--outputtokens",
        "-o", "-O", "-out", "-", "-c", "-v",
    ])
    func matches(_ argument: String) {
        #expect(CommandLineOnlyOption.matches(argument))
    }

    @Test("Leaves everything else alone", arguments: [
        "output", "/tmp/a", "2", "", "--", "---output", "--out", "--out-put", "--indent", "--lint-only",
        "--date-format", "--timezone", "--nonsense", "-1", "-x", "-indent", "-date-format", "\"-o\"",
    ])
    func leavesAlone(_ argument: String) {
        #expect(CommandLineOnlyOption.matches(argument) == false)
    }

    @Test("The lines left out are listed as written, and stay in the file")
    func listsLines() {
        let text = "--indent 2\n  --output /tmp/a b \n--Cache x\r\n--header -o\n--enable -v\n--nonsense 3"
        let config = SwiftFormatConfig.parse(text)
        #expect(config.commandLineOnlyLines == ["--output /tmp/a b", "--Cache x", "--header -o", "--enable -v"])
        #expect(config.commandLineArguments == ["--indent", "2", "--nonsense", "3"])
        #expect(config.serialized() == text)
    }

    @Test("One rule's arguments have its options' values, unless SwiftFormat would read those as options")
    func argumentsForRule() {
        let config = SwiftFormatConfig.parse("--indent 2\n--header -o\n--self remove\n--allman true")
        #expect(config.commandLineArguments(forRule: "braces", optionKeys: ["indent", "header", "allman", "xcode"])
            == ["--rules", "braces", "--indent", "2", "--allman", "true"])
    }

    // MARK: - With SwiftFormat

    /// Each could have SwiftFormat write to `victim`, from one tab or another.
    @MainActor
    @Test("Opening a project overwrites no file its .swiftformat names", arguments: [
        "--output VICTIM", "--cache VICTIM", "--report VICTIM", "--report VICTIM\n--reporter json",
        "--OUTPUT VICTIM", "--header -o\n--nonsense VICTIM", "--disable --cache\n--nonsense VICTIM",
    ])
    func overwritesNothing(_ template: String) async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSCommandLineOnly-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let project = folder.appendingPathComponent("Project")
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let source = "let a = 1;\n"
        let file = project.appendingPathComponent("A.swift")
        try source.write(to: file, atomically: true, encoding: .utf8)
        let victim = folder.appendingPathComponent("victim.txt")
        try "precious".write(to: victim, atomically: true, encoding: .utf8)

        let config = SwiftFormatConfig.parse(template.replacing("VICTIM", with: victim.path))
        let cli = SwiftFormatInProcessActor()

        let impact = ImpactModel(cli: cli)
        impact.extraArguments = config.commandLineArguments
        await impact.runScan(path: project)
        _ = await impact.ruleDiff(ruleID: "semicolons", filePath: file.path)

        let tune = TuneModel(cli: cli)
        tune.extraArguments = config.commandLineArguments
        await tune.runScan(path: project, candidateRuleNames: ["semicolons"])

        let preview = LivePreviewModel(cli: cli, source: source)
        preview.producesChangeList = true
        preview.extraArguments = config.commandLineArguments
        await preview.formatNow()

        #expect(try String(contentsOf: victim, encoding: .utf8) == "precious")
        #expect(try String(contentsOf: file, encoding: .utf8) == source)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted() == ["Project", "victim.txt"])
    }

    @MainActor
    @Test("The audit and preview work as if the line weren't there", arguments: [
        "--output /dev/null", "--lint", "--version", "--help", "--quiet", "--reporter xml", "--config /nowhere",
        "--filelist /nowhere", "--dryrun",
    ])
    func worksWithoutTheLine(_ line: String) async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSCommandLineOnly-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try "let a = 1;\n".write(to: folder.appendingPathComponent("A.swift"), atomically: true, encoding: .utf8)
        let config = SwiftFormatConfig.parse("\(line)\n--cache ignore")
        let cli = SwiftFormatInProcessActor()

        let impact = ImpactModel(cli: cli)
        impact.extraArguments = config.commandLineArguments
        await impact.runScan(path: folder)
        #expect(impact.report?.totalFindings == 1)

        let preview = LivePreviewModel(cli: cli, source: "let a = 1;\n")
        preview.producesChangeList = true
        preview.extraArguments = config.commandLineArguments
        await preview.formatNow()
        #expect(preview.formattedSource == "let a = 1\n")
        #expect(preview.changes.map(\.ruleID) == ["semicolons"])
    }
}

//
//  ConfigModelTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

@Suite("ConfigModel")
@MainActor
struct ConfigModelTests {
    /// A unique temp directory for isolated file I/O.
    private func makeTempDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SFRSConfigTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func writeConfig(_ text: String, in directory: URL) throws -> URL {
        let url = directory.appendingPathComponent(".swiftformat")
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    @Test("Loading parses the file and starts clean")
    func loadsCleanly() throws {
        let directory = try makeTempDirectory()
        let url = try writeConfig("--indent 4\n--disable redundantSelf", in: directory)

        let model = ConfigModel()
        model.load(from: url)

        #expect(model.config.options["indent"] == "4")
        #expect(model.isDirty == false)
        #expect(model.diff.allSatisfy { $0.change == .unchanged })
    }

    @Test("Loading reads through the injected reader — no disk access")
    func loadsViaInjectedReader() {
        let url = URL(fileURLWithPath: "/virtual/.swiftformat")
        let reader = MockSourceFileReader(path: url.path, contents: "--indent 2\n")
        let model = ConfigModel(reader: reader)
        model.load(from: url)

        #expect(model.config.options["indent"] == "2")
        #expect(model.configPath == url)
        #expect(model.isDirty == false)
    }

    @Test("Loading a missing file yields an empty config rooted at the path")
    func loadsMissing() throws {
        let directory = try makeTempDirectory()
        let url = directory.appendingPathComponent(".swiftformat")

        let model = ConfigModel()
        model.load(from: url)

        #expect(model.configPath == url)
        #expect(model.config.lines.isEmpty)
        #expect(model.canSave == false) // nothing to save yet
    }

    @Test("Editing marks the model dirty and produces a diff")
    func editingIsDirty() throws {
        let directory = try makeTempDirectory()
        let url = try writeConfig("--indent 4", in: directory)
        let model = ConfigModel()
        model.load(from: url)

        model.setOption(key: "indent", value: "2")

        #expect(model.isDirty)
        #expect(model.canSave)
        #expect(model.diff.contains { $0.change == .added })
        #expect(model.diff.contains { $0.change == .removed })
    }

    @Test("Saving writes the file, backs up the old one, and resets the baseline")
    func savesWithBackup() throws {
        let directory = try makeTempDirectory()
        let url = try writeConfig("--indent 4", in: directory)
        let model = ConfigModel()
        model.load(from: url)
        model.setOption(key: "indent", value: "2")

        #expect(model.save())
        #expect(model.isDirty == false)

        let onDisk = try String(contentsOf: url, encoding: .utf8)
        #expect(onDisk == "--indent 2")

        // A timestamped .backup of the original was created.
        let backups = try FileManager.default
            .contentsOfDirectory(atPath: directory.path)
            .filter { $0.contains(".backup") }
        #expect(backups.isEmpty == false)
    }

    @Test("A failed save's message names the file a link leads to, not a temporary one")
    func failedSaveNamesTheFile() throws {
        let directory = try makeTempDirectory()
        let url = directory.appendingPathComponent(".swiftformat")
        try FileManager.default.createSymbolicLink(
            atPath: url.path,
            withDestinationPath: "missing/shared.swiftformat"
        )
        let model = ConfigModel()
        model.load(from: url)
        model.setOption(key: "indent", value: "2")

        #expect(model.save() == false)
        // The system words the message, in the user's language, so only the names in it are looked at.
        let message = try #require(model.lastError)
        #expect(message.contains("shared.swiftformat"))
        #expect(message.contains(".tmp") == false)
        #expect(model.isDirty)
    }

    @Test("revert discards edits")
    func reverts() throws {
        let directory = try makeTempDirectory()
        let url = try writeConfig("--indent 4", in: directory)
        let model = ConfigModel()
        model.load(from: url)

        model.setOption(key: "indent", value: "2")
        model.revert()

        #expect(model.isDirty == false)
        #expect(model.config.options["indent"] == "4")
    }

    @Test("setRuleEnabled keeps the config minimal")
    func ruleEnablementMinimal() {
        let model = ConfigModel()
        model.load(from: nil)

        // Disable a default-on rule → recorded in --disable.
        model.setRuleEnabled("redundantSelf", enabled: false, isOnByDefault: true)
        #expect(model.config.disabledRules.contains("redundantSelf"))
        #expect(model.isRuleEnabled("redundantSelf", isOnByDefault: true) == false)

        // Re-enable it (back to default) → override cleared, nothing written.
        model.setRuleEnabled("redundantSelf", enabled: true, isOnByDefault: true)
        #expect(model.config.disabledRules.isEmpty)
        #expect(model.config.serialized().isEmpty)

        // Enable an opt-in rule → recorded in --enable.
        model.setRuleEnabled("isEmpty", enabled: true, isOnByDefault: false)
        #expect(model.config.enabledRules.contains("isEmpty"))
        #expect(model.isRuleEnabled("isEmpty", isOnByDefault: false))
    }

    @Test("commandLineArguments reflect edits")
    func argumentsReflectEdits() {
        let model = ConfigModel()
        model.load(from: nil)
        model.setOption(key: "indent", value: "4")
        model.setRuleEnabled("redundantSelf", enabled: false, isOnByDefault: true)

        #expect(model.commandLineArguments == ["--indent", "4", "--disable", "redundantSelf"])
    }

    @Test("The lines that aren't passed on follow the file, a preset, an edit and Revert")
    func commandLineOnlyLinesFollowEdits() {
        let url = URL(fileURLWithPath: "/virtual/.swiftformat")
        let model = ConfigModel(reader: MockSourceFileReader(path: url.path, contents: "--output /tmp/a\n--indent 2"))
        model.load(from: url)
        #expect(model.commandLineOnlyLines == ["--output /tmp/a"])
        #expect(model.commandLineArguments == ["--indent", "2"])

        model.apply(BuiltInPresets.compact)
        #expect(model.commandLineOnlyLines.isEmpty)

        model.revert()
        model.setOption(key: "header", value: "-o")
        #expect(model.commandLineOnlyLines == ["--output /tmp/a", "--header -o"])
        #expect(model.gitHeaderLines.isEmpty)

        model.setOption(key: "header", value: "By {author}")
        #expect(model.gitHeaderLines == ["--header By {author}"])
        #expect(model.commandLineArguments == ["--indent", "2", "--header", "ignore"])
    }

    @Test("save() with no config path fails with an error")
    func saveWithoutPath() {
        let model = ConfigModel()
        model.setOption(key: "indent", value: "4")

        #expect(model.save() == false)
        #expect(model.lastError != nil)
    }

    @Test("save() to an unwritable location fails with an error")
    func saveFailure() {
        let badURL = URL(fileURLWithPath: "/does-not-exist-\(UUID().uuidString)/.swiftformat")
        let model = ConfigModel()
        model.load(from: badURL)
        model.setOption(key: "indent", value: "4")

        #expect(model.save() == false)
        #expect(model.lastError != nil)
    }
}

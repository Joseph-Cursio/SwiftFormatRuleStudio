//
//  RepeatedListTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Options that a file sets on more than one line.
@Suite("Repeated lists")
struct RepeatedListTests {
    // MARK: - Reading

    /// Fails when the linked SwiftFormat adds up the lines of other options than the list has.
    @Test("The list is the options whose lines SwiftFormat adds up")
    func listMatchesSwiftFormat() throws {
        let added = try optionsArguments.filter { name in
            try preprocessArguments(["--\(name)", "a", "--\(name)", "b"], optionsArguments)[name] == "a,b"
        }
        #expect(Set(added).subtracting(["disable", "enable", "rules"]) == RepeatedListOption.names)
    }

    @Test("Reads repeated lines as SwiftFormat does", arguments: [
        ("--acronyms ID\n--acronyms URL", "ID,URL"),
        ("--acronyms ID,\n--acronyms URL,", "ID,URL"),
        ("--acronyms ID\n--acronyms\n--acronyms URL", "ID,URL"),
        ("--acronyms\n--acronyms ID", "ID"),
        ("--acronyms ID\n--acronyms", "ID"),
        ("--acronyms\n--acronyms", ""),
        ("--acronyms ID, \\\n  URL\n--indent 2\n--acronyms \"UUID\" # c", "ID, URL,UUID"),
        ("--acronyms ID\r\n--acronyms URL\r\n", "ID,URL"),
    ])
    func reads(_ text: String, _ value: String) throws {
        let config = SwiftFormatConfig.parse(text)
        #expect(config.options["acronyms"] == value)
        #expect(config.serialized() == text)
        #expect(try Self.swiftFormatItems(text) == parseCommaDelimitedList(value))
    }

    @Test("A single line's value stays as it was typed", arguments: ["ID,", "ID,,URL", ",", "ID, URL"])
    func keepsSingleValue(_ value: String) {
        #expect(SwiftFormatConfig.parse("--acronyms \(value)").options["acronyms"] == value)
    }

    @Test("The last line counts for a list whose order matters")
    func lastLineCounts() {
        let config = SwiftFormatConfig.parse("--modifier-order a,b\n--modifier-order b,a")
        #expect(config.options["modifier-order"] == "b,a")
    }

    @Test("The allowlist is the rules on all --rules lines", arguments: [
        ("--rules a\n--rules b,c", ["a", "b", "c"]),
        ("--rules a\n--rules", ["a"]),
        ("--rules", []),
    ])
    func addsUpRules(_ text: String, _ rules: [String]) {
        #expect(SwiftFormatConfig.parse(text).explicitRules == rules)
    }

    @Test("One rule's arguments have the values of all lines")
    func argumentsForRule() {
        let config = SwiftFormatConfig.parse("--acronyms ID\n--acronyms URL")
        #expect(config.commandLineArguments(forRule: "acronyms", optionKeys: ["acronyms"])
            == ["--rules", "acronyms", "--acronyms", "ID,URL"])
    }

    // MARK: - Editing

    @Test("A changed list goes on its first line, with the comments of them all", arguments: [
        ("--acronyms ID # a\n--indent 2\n--acronyms URL # b", "--acronyms X # a # b\n--indent 2"),
        ("--acronyms ID\n--acronyms URL # b", "--acronyms X # b"),
        ("--acronyms \"ID\"\n--acronyms URL", "--acronyms \"X\""),
        ("--acronyms ID, \\ # a\n  URL # b\n--acronyms UUID # c", "--acronyms X # a # b # c"),
        ("--acronyms ID, \\ # a\n\n--acronyms URL # b\n--indent 2", "--acronyms X # a # b\n\n--indent 2"),
        ("--acronyms ID # a\r\n--acronyms URL # b\r\n", "--acronyms X # a # b\r\n"),
        ("--acronyms ID # a\r\n--acronyms URL # b\n--indent 2", "--acronyms X # a # b\r\n--indent 2"),
        ("--indent 2 # a\n--acronyms ID\n# b\n--acronyms URL", "--indent 2 # a\n--acronyms X\n# b"),
    ])
    func setsList(_ text: String, _ edited: String) throws {
        let original = SwiftFormatConfig.parse(text)
        var config = original
        config.setOption(key: "acronyms", value: "X", baseline: original)
        #expect(config.serialized() == edited)
        #expect(try Self.swiftFormatItems(edited) == ["X"])

        config.setOption(key: "acronyms", value: try #require(original.options["acronyms"]), baseline: original)
        #expect(config == original)
    }

    @Test("A list cut back to its first line's value keeps the comments of the other lines")
    func cutsToFirstValue() {
        var config = SwiftFormatConfig.parse("--acronyms ID # a\n--indent 2\n--acronyms URL # b")
        config.setOption(key: "acronyms", value: "ID")
        #expect(config.serialized() == "--acronyms ID # a # b\n--indent 2")
    }

    @Test("Set back after another edit, a list has all its values, on one line")
    func setsBackAfterOtherEdit() {
        let original = SwiftFormatConfig.parse("--acronyms ID # a\n--indent 2\n--acronyms URL # b")
        var config = original
        config.setOption(key: "acronyms", value: "X", baseline: original)
        config.setOption(key: "indent", value: "4", baseline: original)
        config.setOption(key: "acronyms", value: "ID,URL", baseline: original)
        #expect(config.serialized() == "--acronyms ID,URL # a # b\n--indent 4")
    }

    @MainActor
    @Test("Typing in the field of a repeated list shows what is typed, and loses no value")
    func types() {
        let text = "--acronyms ID\n--acronyms URL\n"
        let model = ConfigModel(reader: MockSourceFileReader(path: "/p/.swiftformat", contents: text))
        model.load(from: URL(fileURLWithPath: "/p/.swiftformat"))
        let option = FormatOption(name: "--acronyms", summary: "", kind: .list, defaultValue: "ID,URL,UUID")
        for typed in ["ID,URL,", "ID,URL,X", "ID,URL,XY", "ID,URL,X", "ID,URL,"] {
            model.enterOption(option, text: typed)
            #expect(model.config.options["acronyms"] == typed)
            #expect(model.editedText == "--acronyms \(typed)\n")
        }
        model.enterOption(option, text: "ID,URL")
        #expect(model.isDirty == false)
    }

    @Test("SwiftFormat reads any file and edit of repeated lists as the app does")
    func matchesSwiftFormat() throws {
        var random = SplitMix64(seed: 40)
        let values = ["ID", "URL,", " ID, URL", "", ",", ",,", "\"ID, X\"", "ID, \\\n  X", "Y # c", "ID # d"]
        for _ in 0..<3_000 {
            let text = (0..<random.int(in: 1...5))
                .map { _ in random.pick(["--acronyms ", "--acronyms ", "--modifier-order "]) + random.pick(values) }
                .joined(separator: random.int(in: 0...3) == 0 ? "\n# e\n" : "\n")
            var config = SwiftFormatConfig.parse(text)
            let shown = config.options["acronyms"]
            #expect(try Self.swiftFormatItems(text) == shown.map(parseCommaDelimitedList), "\(text.debugDescription)")

            let value = random.pick([shown ?? "", (shown ?? "") + ",Z", "Z", "ID,"])
            config.setOption(key: "acronyms", value: value)
            let edited = config.serialized()
            let context = "\(text.debugDescription) -> \(edited.debugDescription)"
            #expect(config.options["acronyms"] == value, "\(context)")
            #expect(try Self.swiftFormatItems(edited) == parseCommaDelimitedList(value), "\(context)")
        }
    }

    // MARK: - Helpers

    /// The acronyms SwiftFormat reads in a file, or nothing if it sets none.
    private static func swiftFormatItems(_ text: String) throws -> [String]? {
        try parseConfigFile(Data(text.utf8)).first?["acronyms"].map(parseCommaDelimitedList)
    }
}

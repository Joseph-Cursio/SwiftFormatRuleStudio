//
//  ConfigLineSyntaxTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

@Suite("ConfigLineSyntax")
struct ConfigLineSyntaxTests {
    // MARK: - Reading

    @Test("Reads a value as SwiftFormat does", arguments: [
        ("2", "2"),
        ("2 # two", "2"),
        ("2# two", "2"),
        ("\"2\"", "2"),
        ("\"#fileID\" # not #file", "#fileID"),
        ("\\#fileID", "#fileID"),
        ("Acme \"Inc\" Co", "Acme Inc Co"),
        ("\"Acme \\\"Inc\\\" Co\"", "Acme \"Inc\" Co"),
        ("a  b", "a b"),
        ("\"a  b\"", "a  b"),
        ("\"a\\nb\"", "a\\nb"),
        ("a\\nb", "a\\nb"),
        ("\"a # b", "a # b"),
        ("\"\"", ""),
        ("# only a comment", ""),
    ])
    func reads(_ text: String, _ value: String) throws {
        #expect(try Self.studioValue("--header \(text)") == value)
        #expect(try Self.swiftFormatValue("--header \(text)") == value)
    }

    /// Lines are drawn from the characters that matter, so most have several of them.
    @Test("Reads any line as SwiftFormat does")
    func readsLikeSwiftFormat() throws {
        var random = SplitMix64(seed: 35)
        for _ in 0..<5_000 {
            let text = Self.text(from: ["a", "n", " ", "\"", "\\", "#", "\\n", "é", ","], using: &random)
            let line = "--header x\(text)"
            // SwiftFormat joins such a line to the next, and refuses the file if there is none.
            if ConfigLineSyntax.split(line).directive.hasSuffix("\\") { continue }
            // It takes a comma at the end for a list that goes on in the next argument.
            let expected = try Self.swiftFormatValue(line)
            let actual = try Self.studioValue(line)
            #expect(actual == expected || actual == expected + ",", "\(line)")
        }
    }

    // MARK: - Writing

    @Test("Writes quotes only where a value needs them", arguments: [
        ("2", "2"),
        ("Copyright Acme\\nAll rights", "Copyright Acme\\nAll rights"),
        ("#fileID", "\"#fileID\""),
        ("Acme \"Inc\" Co", "\"Acme \\\"Inc\\\" Co\""),
        ("a  b", "\"a  b\""),
        ("a\\b", "\"a\\b\""),
        ("a\\\"b", "a\\\\\\\"b"),
    ])
    func writes(_ value: String, _ text: String) {
        #expect(ConfigLineSyntax.text(for: value) == text)
    }

    @Test("SwiftFormat reads back any value that is written, with or without a comment after it")
    func writtenValuesReadBack() throws {
        var random = SplitMix64(seed: 36)
        for round in 0..<5_000 {
            let middle = Self.text(from: ["a", "n", " ", "\"", "\\", "#", "\\n", "é"], using: &random)
            let value = "x" + middle + random.pick(["x", "\\"])
            let old = ["", "--header old# c", "--header \"old\"  # why \"not\"", "--header old # c"][round % 4]
            let line = SwiftFormatConfig.Line.makeOption(key: "header", value: value, replacing: [old]).rendered
            #expect(try Self.swiftFormatValue(line) == value, "\(line)")
            #expect(try Self.studioValue(line) == value, "\(line)")
        }
    }

    // MARK: - Editing

    @Test("An edit keeps a comment and quotes", arguments: [
        ("--disable a # x, y", "--disable a,todos # x, y"),
        ("--disable \"a, b\"\t# c", "--disable \"a,b,todos\"\t# c"),
        ("--disable # none yet", "--disable todos # none yet"),
        ("--disable a# c\r", "--disable a,todos# c\r"),
    ])
    func addsRule(_ line: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(line)
        config.disableRule("todos")
        #expect(config.serialized() == edited)
    }

    @Test("A rule turned off and on again leaves the file as it was", arguments: [
        "--disable a # x, y", "--disable # none yet", "--disable \"a,b\"\r\n--indent \"2\"\r\n",
        "--disable a, \\ # why\nb\n--indent 2", "--disable a, \\\n  b", "--enable \"a\",\"b\"\n--rules \"c\"",
    ])
    func undoesRule(_ text: String) {
        var config = SwiftFormatConfig.parse(text)
        config.disableRule("todos")
        #expect(config.serialized() != text)
        config.clearRuleOverride("todos")
        #expect(config.serialized() == text)
    }

    @Test("SwiftFormat reads a rule added to a list that goes on in the next line", arguments: [
        "--disable indent, \\ # why\nbraces\n--self remove", "--disable indent, \\\n  braces",
        "--disable \"indent,\\\nbraces\"",
    ])
    func addsRuleToContinuedList(_ text: String) throws {
        var config = SwiftFormatConfig.parse(text)
        config.disableRule("todos")
        let disabled = try #require(parseConfigFile(Data(config.serialized().utf8)).first?["disable"])
        let rules = disabled.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        #expect(rules == ["indent", "braces", "todos"])
    }

    /// Each keystroke in a text field sets the option.
    @MainActor
    @Test("A comment and quotes outlast what is typed on the way", arguments: [
        ("--header Acme# legal", ["Acme\\", "Acme\\n", "Acme\\nInc"], "--header Acme\\nInc# legal"),
        ("--header \"Acme\" # legal", ["Acme\\", "Acme\\n"], "--header \"Acme\\n\" # legal"),
        ("--header \"Acme\" # legal", ["Acme\\", "Acme"], "--header \"Acme\" # legal"),
        ("--header Acme", ["Acme \"", "Acme \"I", "Acme"], "--header Acme"),
        ("--header \"Acme\" # legal", ["A", "", "B", "Bo"], "--header \"Bo\" # legal"),
        ("--header \"  Acme\"", ["  Acme I"], "--header \"  Acme I\""),
        ("--header Acme", ["  Acme I "], "--header Acme I"),
        ("--header \"Acme\"\r", ["Bo"], "--header \"Bo\"\r"),
    ])
    func typing(_ text: String, _ keystrokes: [String], _ edited: String) {
        let url = URL(fileURLWithPath: "/virtual/.swiftformat")
        let model = ConfigModel(reader: MockSourceFileReader(path: url.path, contents: text))
        model.load(from: url)
        let option = FormatOption(name: "--header", summary: "", defaultValue: "ignore")
        for typed in keystrokes { model.enterOption(option, text: typed) }
        #expect(model.editedText == edited)
    }

    @MainActor
    @Test("A preset's options don't take the comments of the file it replaced")
    func presetHasNoOldComments() {
        let url = URL(fileURLWithPath: "/virtual/.swiftformat")
        let model = ConfigModel(reader: MockSourceFileReader(path: url.path, contents: "--indent \"8\" # wide"))
        model.load(from: url)
        model.apply(BuiltInPresets.compact)
        model.setOption(key: "indent", value: "3")
        #expect(model.editedText.hasSuffix("\n--indent 3"))
    }

    // MARK: - What isn't passed on

    @Test("Quotes and backslashes hide no option for the command line, and no header that needs git")
    func hidesNothing() {
        let text = """
        --header "-o"
        --header \\-o
        --disable "--version"
        --header "{author}"
        --header {auth\\or} # me
        """
        let config = SwiftFormatConfig.parse(text)
        #expect(config.commandLineOnlyLines == ["--header \"-o\"", "--header \\-o", "--disable \"--version\""])
        #expect(config.gitHeaderLines == ["--header \"{author}\"", "--header {auth\\or} # me"])
        #expect(config.commandLineArguments == ["--header", "ignore", "--header", "ignore"])
    }

    // MARK: - With SwiftFormat

    @MainActor
    @Test("The preview runs with quotes and comments in the file")
    func previews() async {
        let config = SwiftFormatConfig.parse("""
        --indent "2" # two spaces
        --header "Copyright \\"Acme\\" #1" # legal
        --disable semicolons # we like them
        """)
        let preview = LivePreviewModel(cli: SwiftFormatInProcessActor(), source: "func a() {\n    b();\n}\n")
        preview.extraArguments = config.commandLineArguments
        await preview.formatNow()
        #expect(preview.formattedSource == "// Copyright \"Acme\" #1\n\nfunc a() {\n  b();\n}\n")
    }

    // MARK: - Helpers

    private static func text(from parts: [String], using random: inout SplitMix64) -> String {
        (0..<random.int(in: 0...8)).map { _ in random.pick(parts) }.joined()
    }

    private static func studioValue(_ line: String) throws -> String {
        try #require(SwiftFormatConfig.parse(line).options["header"])
    }

    private static func swiftFormatValue(_ line: String) throws -> String {
        try #require(parseConfigFile(Data(line.utf8)).first?["header"])
    }
}

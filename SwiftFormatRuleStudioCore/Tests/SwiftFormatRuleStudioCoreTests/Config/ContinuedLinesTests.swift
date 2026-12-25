//
//  ContinuedLinesTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Directives that go on in the next line, after a backslash.
@Suite("Continued lines")
struct ContinuedLinesTests {
    // MARK: - Reading

    @Test("Reads continued lines as SwiftFormat does", arguments: [
        ("--disable a, \\\n  b", ["disable": "a,b"]),
        ("--disable \\\n  a, \\ # why\n  # not c\n  b # d\n--indent 2", ["disable": "a,b", "indent": "2"]),
        ("--acronyms ID, \\\n\n--indent 2", ["acronyms": "ID,", "indent": "2"]),
        ("--ind\\\nent 2", ["indent": "2"]),
        ("\\\n--indent 2", ["indent": "2"]),
        ("# a \\\n--indent 2", ["indent": "2"]),
        ("--header \"a # \\\n\" # d\"", ["header": "a # "]),
        ("--header a\\\\\n\n--indent 2", ["header": "a--indent 2"]),
        // SwiftFormat takes a Windows line ending for two line breaks.
        ("--disable a, \\\r\n--indent 2\r\n", ["disable": "a", "indent": "2"]),
        ("--header a\\\\\r\n--indent 2\r\n", ["header": "a--indent 2"]),
        ("--disable a, \\\n# c\r\n--indent 2", ["disable": "a", "indent": "2"]),
    ])
    func reads(_ text: String, _ values: [String: String]) throws {
        let config = SwiftFormatConfig.parse(text)
        #expect(Self.values(config) == values)
        #expect(config.serialized() == text)
        #expect(try Self.withoutEmptyRules(Self.swiftFormatValues(text)) == Self.normalized(values))
    }

    @Test("Reads any file as SwiftFormat does, and writes it back as it was")
    func readsLikeSwiftFormat() {
        var random = SplitMix64(seed: 37)
        var readCount = 0
        for _ in 0..<6_000 {
            let text = Self.text(using: &random)
            let config = SwiftFormatConfig.parse(text)
            #expect(config.serialized() == text)
            guard let expected = try? Self.swiftFormatValues(text), Self.isOrdinary(config) else { continue }
            readCount += 1
            let values = Self.normalized(Self.values(config))
            #expect(values == Self.withoutEmptyRules(expected), "\(text.debugDescription)")
        }
        #expect(readCount > 500)
    }

    // MARK: - Editing rules

    @Test("Adding a rule keeps the lines and comments", arguments: [
        ("--disable a, \\\n  b", "--disable a, \\\n  b,todos"),
        ("--disable a, \\ # why\n  # c\n  b  # d", "--disable a, \\ # why\n  # c\n  b,todos  # d"),
        ("--disable \"a,\\\nb\"", "--disable \"a,\\\nb,todos\""),
        ("--disable \"a, \\\n  b\" # why", "--disable \"a, \\\n  b,todos\" # why"),
        ("--disable a, \\\n", "--disable a, todos \\\n"),
        ("--disable a, \\", "--disable a,todos"),
        ("--disable \\\n  # none\n", "--disable todos # none\n"),
    ])
    func addsRule(_ text: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(text)
        config.disableRule("todos")
        #expect(config.serialized() == edited)
    }

    @Test("Removing a rule keeps the other lines and comments", arguments: [
        ("--disable a, \\\n  todos, \\\n  b", "--disable a, \\\n  b"),
        ("--disable a, \\\n  todos", "--disable a"),
        ("--disable a, \\ # why\n  todos", "--disable a # why"),
        ("--disable todos, \\\n  b", "--disable \\\n  b"),
        ("--disable a, \\\n  b, todos, c", "--disable a, \\\n  b, c"),
        ("--disable a \\\n  , todos \\\n  , b", "--disable a \\\n  , b"),
        ("--disable a, \\\n  todos, \\ # flaky\n  b", "--disable a, \\\n  # flaky\n  b"),
        ("--disable a, \\\n  todos # flaky", "--disable a\n  # flaky"),
        ("--disable a, \\\n  to\\\ndos # flaky\n--indent 2", "--disable a # flaky\n--indent 2"),
        ("--disable \"a, \\\n  todos, \\\n  b\" # todos is flaky", "--disable \"a, \\\n  b\" # todos is flaky"),
        ("--disable \"todos, \\\n  todos\" # todos is flaky", "--disable # todos is flaky"),
        ("--disable todos, \\\n  todos-x", "--disable \\\n  todos-x"),
        ("--disable \\\n  todos\n--indent 2", "--indent 2"),
        ("--disable \\\n  todos # flaky\n--indent 2", "--disable # flaky\n--indent 2"),
    ])
    func removesRule(_ text: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(text)
        config.clearRuleOverride("todos")
        #expect(config.serialized() == edited)
    }

    @Test("SwiftFormat reads any edited file as the app does")
    func editsLikeSwiftFormat() {
        var random = SplitMix64(seed: 73)
        var editCount = 0
        for _ in 0..<6_000 {
            let text = Self.text(using: &random)
            var config = SwiftFormatConfig.parse(text)
            guard (try? Self.swiftFormatValues(text)) != nil, Self.isOrdinary(config) else { continue }
            for _ in 0..<3 {
                let before = config
                let rule = random.pick(["a", "b", "todos"])
                let edit = random.int(in: 0...4)
                let isRuleEdit = edit < 3
                switch edit {
                case 0: config.disableRule(rule)
                case 1: config.enableRule(rule)
                case 2: config.clearRuleOverride(rule)
                case 3: config.setOption(key: "indent", value: random.pick(["2", "4"]))
                default: config.setOption(key: "header", value: random.pick(["x", "x\\", "\\", "x # \"", "x\\\\"]))
                }
                let edited = config.serialized()
                let context = "\(before.serialized().debugDescription) -> \(edited.debugDescription)"
                let values = Self.normalized(Self.values(config))
                let expected = try? Self.swiftFormatValues(edited)
                #expect(expected.map(Self.withoutEmptyRules) == values, "\(context)")
                #expect(Self.normalized(Self.values(SwiftFormatConfig.parse(edited))) == values, "\(context)")
                // An option that is set more than once goes on its first line, and loses the others.
                if isRuleEdit {
                    #expect(Self.comments(edited) == Self.comments(before.serialized()), "\(context)")
                }
                editCount += 1
            }
        }
        #expect(editCount > 1_000)
    }

    // MARK: - Editing options

    @Test("A changed value goes on one line, with the comments after it", arguments: [
        ("--acronyms ID, \\ # why\n  # c\n  URL # d\n--indent 2", "--acronyms UUID # why # c # d\n--indent 2"),
        ("--acronyms \"ID, \\\n  URL\"\n", "--acronyms \"UUID\"\n"),
        ("--acronyms \"ID, \\\n  URL\" # why", "--acronyms \"UUID\" # why"),
        ("--acronyms ID, \\\n\n--indent 2", "--acronyms UUID\n\n--indent 2"),
        ("--acronyms ID, \\", "--acronyms UUID"),
    ])
    func setsOption(_ text: String, _ edited: String) {
        let original = SwiftFormatConfig.parse(text)
        var config = original
        config.setOption(key: "acronyms", value: "UUID", baseline: original)
        #expect(config.serialized() == edited)

        config.setOption(key: "acronyms", value: original.options["acronyms"] ?? "", baseline: original)
        #expect(config.serialized() == text)
    }

    @Test("A new line isn't taken for the rest of the one before it", arguments: [
        ("--disable a, \\", "--disable a, \\\n\n--indent 2"),
        ("--disable a, \\\n# c", "--disable a, \\\n# c\n\n--indent 2"),
        ("--disable a, \\\n", "--disable a, \\\n\n--indent 2"),
        ("# a\r\n--disable a, \\", "# a\r\n--disable a, \\\r\n--indent 2"),
    ])
    func addsLine(_ text: String, _ edited: String) throws {
        var config = SwiftFormatConfig.parse(text)
        config.setOption(key: "indent", value: "2")
        #expect(config.serialized() == edited)
        #expect(try Self.withoutEmptyRules(Self.swiftFormatValues(edited)) == ["disable": "a", "indent": "2"])
    }

    @Test("A line that is put back isn't taken for the start of the next one")
    func putsLineBack() throws {
        let original = SwiftFormatConfig.parse("--acronyms ID \\")
        var config = original
        config.setOption(key: "acronyms", value: "UUID", baseline: original)
        config.setOption(key: "indent", value: "2", baseline: original)
        config.setOption(key: "acronyms", value: "ID", baseline: original)
        #expect(try Self.swiftFormatValues(config.serialized()) == ["acronyms": "ID", "indent": "2"])
    }

    @Test("Removing the last line leaves no backslash at the end of the file")
    func removesLastLine() throws {
        var config = SwiftFormatConfig.parse("--disable a, \\\r\n--indent 2")
        config.removeOption(key: "indent")
        #expect(config.serialized() == "--disable a, \\\r\n")
        #expect(try Self.swiftFormatValues(config.serialized()) == ["disable": "a"])
    }

    @Test("A backslash at the end of a value doesn't take in the next line")
    func writesBackslash() throws {
        var config = SwiftFormatConfig.parse("--header x\n--indent 2")
        config.setOption(key: "header", value: "Acme\\")
        #expect(config.serialized() == "--header Acme\\\\\"\"\n--indent 2")
        #expect(try Self.swiftFormatValues(config.serialized()) == ["header": "Acme\\", "indent": "2"])
    }

    @Test("A line that isn't passed on is listed on one line")
    func listsOneLine() {
        let config = SwiftFormatConfig.parse("--header \\ # me\n  {author.name}\n--output \\\n  /tmp/a")
        #expect(config.gitHeaderLines == ["--header {author.name}"])
        #expect(config.commandLineOnlyLines == ["--output /tmp/a"])
    }

    // MARK: - Helpers

    /// A file whose lines often go on in the next.
    private static func text(using random: inout SplitMix64) -> String {
        let starts = [
            "--disable a", "--disable ", "--enable todos,b", "--header x", "--indent 4", "  a", "", "# c", "\\",
        ]
        let middles = ["", "", ",b", ", todos", " \"b,", "\"", "\\", ", c # d", ",", " \"b, a", "b\", a"]
        let ends = ["", "", "", " \\", " \\", ", \\", "\\", " \\ # e", " # f"]
        return (0..<random.int(in: 1...5))
            .map { _ in random.pick(starts) + random.pick(middles) + random.pick(ends) }
            .joined(separator: random.int(in: 0...5) == 0 ? "\r\n" : "\n")
    }

    private static func values(_ config: SwiftFormatConfig) -> [String: String] {
        var values = config.options
        for case let .ruleDirective(kind, rules, _) in config.lines {
            values[kind.rawValue] = ((values[kind.rawValue].map { [$0] } ?? []) + rules).joined(separator: ",")
        }
        return values
    }

    private static func swiftFormatValues(_ text: String) throws -> [String: String] {
        try parseConfigFile(Data(text.utf8)).first ?? [:]
    }

    /// The app's values as SwiftFormat has them: without one comma at the end.
    private static func normalized(_ values: [String: String]) -> [String: String] {
        withoutEmptyRules(values.mapValues { $0.hasSuffix(",") && $0 != "," ? String($0.dropLast()) : $0 })
    }

    /// Lists as SwiftFormat reads them later, without spaces and empty rules.
    private static func withoutEmptyRules(_ values: [String: String]) -> [String: String] {
        var result = values
        for key in ["disable", "enable"] {
            result[key] = values[key]?.split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .joined(separator: ",")
        }
        return result
    }

    /// The comments of the file, each a letter.
    private static func comments(_ text: String) -> String {
        ConfigLineSyntax.directives(in: text.components(separatedBy: "\n"))
            .flatMap { ConfigLineSyntax.splitLines($0.components(separatedBy: "\n")) }
            .flatMap { $0.ending.components(separatedBy: "# ").dropFirst() }
            .map { String($0.prefix(1)) }
            .joined()
    }

    /// Whether the app read these lines as SwiftFormat does before it joined any: none is an option
    /// with an escaped name, a value that looks like an option, or one with a quote that never ends.
    private static func isOrdinary(_ config: SwiftFormatConfig) -> Bool {
        config.lines.allSatisfy { line in
            if line.isBlankOrComment { return true }
            let directive = ConfigLineSyntax.directive(in: line.rendered)
            return !directive.hasPrefix("\\") && !directive.dropFirst(2).contains("--")
                && directive.count { $0 == "\"" }.isMultiple(of: 2) && !directive.hasSuffix("\\")
        }
    }
}

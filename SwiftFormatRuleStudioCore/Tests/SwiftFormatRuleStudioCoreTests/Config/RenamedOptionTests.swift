//
//  RenamedOptionTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Options that a file sets under a name SwiftFormat has since replaced with another word.
@Suite("Renamed options")
struct RenamedOptionTests {
    // MARK: - Against SwiftFormat

    /// Fails when the linked SwiftFormat has renamed other options, or applies them in another order.
    @Test("The list is the options SwiftFormat has renamed, in the order it applies them")
    func listMatchesSwiftFormat() {
        let renamed = Descriptors.all
            .filter { $0.isRenamed || $0.argumentName == "commas" }
            .map { [$0.argumentName, $0.newArgumentName ?? "trailing-commas"] }
        #expect(RenamedOption.all.map { [$0.oldName, $0.name] } == renamed)
    }

    /// Fails when there is another one, which may have to go in the list.
    @Test("The other deprecated options have no single one that replaces them")
    func otherDeprecatedOptions() {
        let others = Set(deprecatedArguments).subtracting(RenamedOption.all.map(\.oldName))
        #expect(others == ["comments", "insert-lines", "remove-lines", "experimental", "var-attributes"])
    }

    @Test("Each value means the same under the current name")
    func valuesMeanTheSame() throws {
        for (oldName, name) in RenamedOption.all {
            for value in try Self.values(of: oldName) {
                let current = RenamedOption.current(name: oldName, value: value)
                #expect(current.name == name)
                let read = try preprocessArguments(["--\(oldName)", value], optionsArguments)
                let passed = try preprocessArguments(["--\(name)", current.value], optionsArguments)
                #expect(try Self.meaning(passed, of: name) == Self.meaning(read, of: name), "--\(oldName) \(value)")
            }
        }
    }

    @Test("SwiftFormat reads any file and edit with earlier names as the app does")
    func matchesSwiftFormat() throws {
        var random = SplitMix64(seed: 41)
        let names = Set(RenamedOption.all.map(\.name)).sorted()
        var values: [String: [String]] = [:]
        for name in names + RenamedOption.all.map(\.oldName) { values[name] = try Self.values(of: name) }
        for _ in 0..<500 {
            let name = random.pick(names)
            let spellings = [name] + RenamedOption.all.filter { $0.name == name }.map(\.oldName)
            let text = try (0..<random.int(in: 1...4)).map { _ in
                let spelling = random.pick(spellings)
                let written = random.int(in: 0...2) == 0 ? spelling.filter { $0 != "-" }.uppercased() : spelling
                return "--\(written) \(random.pick(try #require(values[spelling])))"
            }.joined(separator: "\n")
            var config = SwiftFormatConfig.parse(text)
            #expect(config.serialized() == text)
            try Self.expectSameReading(config, text, name)

            let value = random.pick(try #require(values[name]))
            config.setOption(key: name, value: value)
            #expect(config.options == [name: value], "\(text.debugDescription)")
            // Set to the value it has, a repeated list stays on its lines.
            #expect(config.lines.count == 1 || config.serialized() == text, "\(text.debugDescription)")
            try Self.expectSameReading(config, config.serialized(), name)

            config = SwiftFormatConfig.parse(text)
            config.removeOption(key: name)
            #expect(config.lines.isEmpty, "\(text.debugDescription)")
        }
    }

    // MARK: - Reading

    @Test("The earlier name counts, wherever its line is", arguments: [
        ("--wrap-elements preserve", "wrap-collections", "preserve"),
        ("--wrapelements preserve\n--wrap-collections disabled", "wrap-collections", "preserve"),
        ("--wrap-collections disabled\n--WrapElements preserve", "wrap-collections", "preserve"),
        ("--wrap-elements disabled\n--wrap-elements preserve", "wrap-collections", "preserve"),
        ("--non-complex-attrs a\n--non-complex-attributes b\n--non-complex-attrs c", "non-complex-attributes", "a,c"),
        ("--inlined-for-each convert\n--one-line-for-each ignore\n--single-line-for-each ignore",
         "single-line-for-each", "convert"),
        ("--commas inline", "trailing-commas", "never"),
        ("--commas TRUE", "trailing-commas", "always"),
        ("--commas collections-only", "trailing-commas", "collections-only"),
        ("--commas inline,", "trailing-commas", "never"),
        ("--empty void", "void-type", "Void"),
        ("--empty tuples", "void-type", "tuple"),
    ])
    func reads(_ text: String, _ name: String, _ value: String) {
        let config = SwiftFormatConfig.parse(text)
        #expect(config.options == [name: value])
        #expect(config.serialized() == text)
    }

    @Test("Other deprecated options stay as they are")
    func leavesOthers() {
        let config = SwiftFormatConfig.parse("--var-attributes same-line")
        #expect(config.options == ["var-attributes": "same-line"])
        #expect(config.commandLineArguments == ["--var-attributes", "same-line"])
    }

    /// The Tune tab adds the value it tries. SwiftFormat would ignore that if it got `--commas` too.
    @Test("A value added to the config's arguments replaces the config's")
    func argumentsCanBeReplaced() throws {
        let config = SwiftFormatConfig.parse("--trailing-commas always\n--commas inline\n--indent 2")
        #expect(config.commandLineArguments == ["--trailing-commas", "never", "--indent", "2"])

        let arguments = config.commandLineArguments + ["--trailing-commas", "collections-only"]
        let read = try preprocessArguments(arguments, optionsArguments)
        #expect(try Self.meaning(read, of: "trailing-commas") == "collections-only")
    }

    // MARK: - Editing

    @Test("Setting an option replaces the lines with its earlier name", arguments: [
        ("--wrap-elements preserve # a\n--indent 2", "--wrap-collections disabled # a\n--indent 2"),
        ("--wrap-collections preserve\n--indent 2\n--wrapelements preserve", "--wrap-collections disabled\n--indent 2"),
        ("--wrap-elements disabled # a", "--wrap-elements disabled # a"),
    ])
    func setsOption(_ text: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(text)
        config.setOption(key: "wrap-collections", value: "disabled")
        #expect(config.serialized() == edited)
    }

    @Test("A changed list keeps the comments of its lines under both names")
    func setsList() {
        let text = "--non-complex-attrs a # a\n--non-complex-attributes b # b"
        let original = SwiftFormatConfig.parse(text)
        var config = original
        config.setOption(key: "non-complex-attributes", value: "a,c", baseline: original)
        #expect(config.serialized() == "--non-complex-attributes a,c # a # b")
        config.setOption(key: "non-complex-attributes", value: "a", baseline: original)
        #expect(config.serialized() == text)
    }

    @MainActor
    @Test("Set back to the value it shows, an option under its earlier name leaves nothing to save")
    func setsBack() {
        let model = ConfigModel(reader: MockSourceFileReader(path: "/p/.swiftformat", contents: "--commas inline\n"))
        model.load(from: URL(fileURLWithPath: "/p/.swiftformat"))
        model.setOption(key: "trailing-commas", value: "always")
        #expect(model.editedText == "--trailing-commas always\n")
        model.setOption(key: "trailing-commas", value: "never")
        #expect(model.isDirty == false)
    }

    // MARK: - Helpers

    /// Values that SwiftFormat accepts for the option, those it doesn't document included.
    private static func values(of name: String) throws -> [String] {
        let candidates = [
            "never", "always", "collections-only", "multi-element-lists", "inline", "Inline", "true", "TRUE", "false",
            "void", "Void", "VOID", "tuple", "tuples", "()", "uppercase", "upper", "lowercase", "lower",
            "before-first", "after-first", "preserve", "disabled", "default", "public,static", "static,public",
            "ignore", "convert", "explicit", "inferred", "infer-locals-only", "after-property",
            "prev-line", "same-line", "@A,@B", "@C", "none", "alphabetize", "first-appearance-sort", "0", "12",
        ]
        let values = candidates.filter { (try? meaning([name: $0], of: name)) != nil }
        try #require(values.count > 1)
        // SwiftFormat ignores a comma at the end of any value.
        return values + values.map { "\($0)," }
    }

    /// The value SwiftFormat ends up with for an option, given all arguments.
    private static func meaning(_ arguments: [String: String], of name: String) throws -> String {
        let options = try #require(try formatOptionsFor(arguments))
        return try #require(Descriptors.byName[name]).fromOptions(options)
    }

    private static func expectSameReading(_ config: SwiftFormatConfig, _ text: String, _ name: String) throws {
        let context = Comment(rawValue: text.debugDescription)
        let expected = try meaning(#require(parseConfigFile(Data(text.utf8)).first), of: name)
        #expect(Array(config.options.keys) == [name], context)
        let options = try preprocessArguments(["--\(name)", #require(config.options[name])], optionsArguments)
        #expect(try meaning(options, of: name) == expected, context)
        let arguments = try preprocessArguments(config.commandLineArguments, optionsArguments)
        #expect(try meaning(arguments, of: name) == expected, context)
    }
}

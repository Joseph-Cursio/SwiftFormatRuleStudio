//
//  ConfigPartsTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Files with several parts for every file: the lines above the first section, and sections without
/// a `--filter`. SwiftFormat reads each on its own and then merges them.
@Suite("Config parts")
struct ConfigPartsTests {
    // MARK: - Reading

    @Test("Reads the parts as SwiftFormat merges them", arguments: [
        "--disable braces\n[S]\n--rules todos,isEmpty",
        "--acronyms ID\n[S]\n--acronyms URL",
        "--acronyms ID\n[S]\n--acronyms URL\n--acronyms UUID",
        "--wrap-elements after-first\n[S]\n--wrap-collections before-first",
        "--wrap-collections before-first\n[S]\n--wrap-elements after-first",
        "--commas always\n[S]\n--trailing-commas never",
        "--enable isEmpty\n[S]\n--disable all",
        "--enable all\n[S]\n--disable todos",
        "--enable ALL\n[S]\n--disable isEmpty\n[T]\n--enable ISEMPTY",
        "--enable ALL\n[S]\n--disable isEmpty",
        "--enable all,sortedImports\n[S]\n--disable todos",
        "--disable all\n[S]\n--enable todos",
        "--disable all\n--enable braces\n[S]\n--enable indent\n[T]\n--disable todos",
        "--disable all\n[S]\n--enable all",
        "--enable sortedImports\n[S]\n--disable all",
        "--disable sortedImports,todos\n[S]\n--enable all",
        "--rules todos,braces\n[S]\n--disable Todos",
        "--rules all\n[S]\n--disable todos",
        "--rules todos\n[S]\n--rules",
        "--rules todos\n--enable isEmpty\n[S]\n--rules braces\n--disable semicolons",
        "--enable isEmpty\n[S]\n--enable isEmpty\n--disable isEmpty",
        "--lint-only todos\n[S]\n--disable todos",
        "--lint-only todos,braces\n[S]\n--enable todos",
        "--lint-only todos\n[S]\n--lint-only isEmpty",
        "--lint-only todos\n[S]\n--rules braces",
        "--exclude a\n[S]\n--exclude b\n--unexclude c\n[T]\n--unexclude d",
        "--indent 2\n[S]\n--indent 3\n[T]\n--filter t\n--indent 5\n--rules braces",
    ])
    func reads(_ text: String) throws {
        let config = SwiftFormatConfig.parse(text)
        #expect(try ConfigMeaning(of: config) == ConfigMeaning(ofFile: text))
        #expect(config.serialized() == text)
    }

    @Test("Shows the values and lists that count")
    func shows() {
        let config = SwiftFormatConfig.parse("""
        --acronyms ID
        --enable isEmpty,todos
        --disable braces
        [S]
        --acronyms URL
        --disable Todos
        """)
        #expect(config.options == ["acronyms": "URL"])
        #expect(config.enabledRules == ["isEmpty"])
        #expect(config.disabledRules == ["braces", "Todos"])
        #expect(config.commandLineArguments
            == ["--acronyms", "URL", "--disable", "braces,Todos", "--enable", "isEmpty"])
    }

    /// The parts after `all` keep a rule. With `all` alone the switches are wrong, as in a file with one part:
    /// https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    @Test("A rule's switch shows what SwiftFormat has, and changes it", arguments: [
        "--disable todos, braces\n[S]\n--enable todos",
        "--enable todos, isEmpty\n[S]\n--disable todos",
        "--disable all\n[S]\n--enable braces, indent",
        "--enable all\n[S]\n--disable todos, indent",
        "--disable all\n--enable braces\n[S]\n--enable indent",
        "--disable all\n[S]\n--enable todos, indent\n[T]\n--filter t\n--enable braces",
    ])
    @MainActor
    func switches(_ text: String) throws {
        for rule in ["todos", "braces", "isEmpty", "semicolons"] {
            let isOnByDefault = rule != "isEmpty"
            let model = ConfigModel(reader: MockSourceFileReader(path: "/p/.swiftformat", contents: text))
            model.load(from: URL(fileURLWithPath: "/p/.swiftformat"))
            var isOn = model.isRuleEnabled(rule, isOnByDefault: isOnByDefault)
            #expect(try isOn == ConfigMeaning(ofFile: text).lintRules.contains(rule), "\(rule)")

            for _ in 0..<2 {
                isOn.toggle()
                model.setRuleEnabled(rule, enabled: isOn, isOnByDefault: isOnByDefault)
                #expect(model.isRuleEnabled(rule, isOnByDefault: isOnByDefault) == isOn, "\(rule)")
                let edited = try ConfigMeaning(ofFile: model.config.serialized())
                #expect(edited.lintRules.contains(rule) == isOn, "\(rule)")
            }
        }
    }

    @Test("A file whose one part is a section is read as if it had no header")
    func partUnderHeader() {
        let text = "--disable ALL\n--indent 2\n--disable todos\n--lint-only braces"
        #expect(SwiftFormatConfig.parse("[S]\n" + text).commandLineArguments
            == SwiftFormatConfig.parse(text).commandLineArguments)
        #expect(SwiftFormatConfig.parse("[S]\n" + text).options == SwiftFormatConfig.parse(text).options)
    }

    // MARK: - Editing

    @Test("A rule goes on a line that no later part overrides", arguments: [
        ("--disable braces\n[S]\n--rules todos", "--disable braces\n[S]\n--rules todos\n--disable todos"),
        ("[S]\n--rules todos\n--disable braces\n[T]\n--indent 2",
         "[S]\n--rules todos\n--disable braces,todos\n[T]\n--indent 2"),
        ("--disable braces\n[S]\n--enable all\n[T]\n--indent 2",
         "--disable braces\n[S]\n--enable all\n[T]\n--indent 2\n--disable todos"),
        ("--enable all\n--disable braces\n[S]\n--disable indent",
         "--enable all\n--disable braces\n[S]\n--disable indent,todos"),
        ("--enable all\n--disable braces\n[S]\n--indent 2",
         "--enable all\n--disable braces\n[S]\n--indent 2\n--disable todos"),
        ("--disable braces\n[S]\n--rules", "--disable braces,todos\n[S]\n--rules"),
        ("--disable braces\n[S]\n--filter a\n--rules todos", "--disable braces,todos\n[S]\n--filter a\n--rules todos"),
        ("--disable todos\n[S]\n--rules todos", "--disable todos\n[S]\n--rules todos\n--disable todos"),
    ])
    func disablesRule(_ text: String, _ expected: String) throws {
        var config = SwiftFormatConfig.parse(text)
        config.disableRule("todos")
        #expect(config.serialized() == expected)
        #expect(try ConfigMeaning(ofFile: expected).lintRules.contains("todos") == false)
    }

    @Test("An opt-in rule goes on a line that no later part overrides", arguments: [
        ("--enable todos\n[S]\n--disable all", "--enable todos\n[S]\n--disable all\n--enable isEmpty"),
        ("--enable todos\n[S]\n--rules braces", "--enable todos\n[S]\n--rules braces\n--enable isEmpty"),
        ("--enable todos\n[S]\n--disable braces", "--enable todos,isEmpty\n[S]\n--disable braces"),
    ])
    func enablesRule(_ text: String, _ expected: String) throws {
        var config = SwiftFormatConfig.parse(text)
        config.enableRule("isEmpty")
        #expect(config.serialized() == expected)
        #expect(try ConfigMeaning(ofFile: expected).lintRules.contains("isEmpty"))
    }

    @Test("A list that a later part replaces can be set to what all of its lines add up to")
    func setsList() {
        let baseline = SwiftFormatConfig.parse("--acronyms ID\n[S]\n--acronyms URL")
        var config = baseline
        config.setOption(key: "acronyms", value: "ID,URL", baseline: baseline)
        #expect(config.serialized() == "--acronyms ID,URL\n[S]")
        config.setOption(key: "acronyms", value: "URL", baseline: baseline)
        #expect(config.serialized() == baseline.serialized())
    }

    @Test("Random files mean the same to SwiftFormat, and edits take effect")
    func randomFiles() throws {
        var random = SplitMix64(seed: 73)
        for _ in 0..<10 {
            let text = Self.text(using: &random)
            var config = SwiftFormatConfig.parse(text)
            #expect(try ConfigMeaning(of: config) == ConfigMeaning(ofFile: text), "\(text.debugDescription)")

            let rule = random.pick(["todos", "braces", "isEmpty"])
            config.setOption(key: "acronyms", value: "Http")
            config.disableRule(rule)
            let disabled = try ConfigMeaning(ofFile: config.serialized())
            #expect(try ConfigMeaning(of: config) == disabled, "\(text.debugDescription)")
            #expect(disabled.options["acronyms"] == "Http", "\(text.debugDescription)")
            #expect(disabled.lintRules.contains(rule) == false, "\(text.debugDescription)")

            config.enableRule(rule)
            let enabled = try ConfigMeaning(ofFile: config.serialized())
            #expect(try ConfigMeaning(of: config) == enabled, "\(text.debugDescription)")
            #expect(enabled.lintRules.contains(rule), "\(text.debugDescription)")
        }
    }

    // MARK: - Helpers

    /// A file with up to four parts, and sections that have a filter between them.
    ///
    /// It has no `--enable all` or `--lint-only`, as `--disable` does nothing in the same part:
    /// https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33. Nor has it `--rules` without a
    /// rule. With a `--disable` in the same part, SwiftFormat then forgets what earlier parts disable.
    private static func text(using random: inout SplitMix64) -> String {
        let shapes = [
            "", "# note", "--indent 2", "--indent 4 # c", "--acronyms ID", "--acronyms URL,", "--exclude a",
            "--exclude b", "--commas always", "--trailing-commas never", "--disable todos", "--disable braces, isEmpty",
            "--disable all", "--enable isEmpty", "--enable TODOS, \\\n  sortedImports",
            "--rules todos,isEmpty", "--rules braces",
        ]
        let headers = ["[A]", "[] # c", "[B]\n--filter b"]
        return (0..<random.int(in: 1...4)).map { index in
            let lines = (0..<random.int(in: 0...4)).map { _ in random.pick(shapes) }
            return ((index == 0 ? [] : [random.pick(headers)]) + lines).joined(separator: "\n")
        }.joined(separator: "\n")
    }
}

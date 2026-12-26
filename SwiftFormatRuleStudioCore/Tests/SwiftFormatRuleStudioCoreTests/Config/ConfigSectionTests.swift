//
//  ConfigSectionTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Files with `[section]` lines, and sections that a `--filter` limits to some of the files.
@Suite("Config sections")
struct ConfigSectionTests {
    // MARK: - Reading

    @Test("Ignores a section exactly when SwiftFormat has a filter for it", arguments: [
        ("[Tests]\n--filter **/Tests/**\n--indent 2", ["[Tests]"]),
        ("  [Tests] # mine\n--FILTER a", ["[Tests] # mine"]),
        ("[Tests]\n--filter\n--indent 2", ["[Tests]"]),
        ("[Tests]\n-filter a", ["[Tests]"]),
        ("[Tests]\n-F a", ["[Tests]"]),
        ("[]\n--filter a", ["[]"]),
        ("[a] b\n--filter a", ["[a] b"]),
        ("[A]\n--filter a\n[B]\n--indent 2\n[C]\n--filter c", ["[A]", "[C]"]),
        ("[A] \\\n  b\n--filter a", ["[A] b"]),
        ("[A]\r\n--filter a\r\n", ["[A]"]),
        ("[A]\n--indent 2\n# --filter a", []),
        ("[A]\n--indent 2", []),
        ("[A]\n-e a", []),
        ("--disable todos, \\\n[A]\n--indent 2", []),
        ("# [A]\n--indent 2", []),
    ])
    func ignoredSections(_ text: String, _ sections: [String]) throws {
        let config = SwiftFormatConfig.parse(text)
        #expect(config.ignoredSections == sections)
        #expect(config.serialized() == text)
        #expect(try parseConfigFile(Data(text.utf8)).count { $0["filter"] != nil } == sections.count)
    }

    @Test("A --filter above the first section leaves the lines the project's")
    func filterWithoutSection() {
        let config = SwiftFormatConfig.parse("--filter a\n--indent 2\n[B]\n--filter b\n--indent 3")
        #expect(config.options["indent"] == "2")
        #expect(config.ignoredSections == ["[B]"])
    }

    @Test("Nothing in a filtered section counts for the project")
    func readsNothing() {
        let config = SwiftFormatConfig.parse("""
        --wrap-collections before-first
        [Tests]
        --filter a
        --wrap-elements after-first
        --rules indent
        --enable isEmpty
        --disable todos
        --header "{author}"
        --output /tmp/a
        """)
        #expect(config.options == ["wrap-collections": "before-first"])
        #expect(config.explicitRules == nil)
        #expect(config.enabledRules.isEmpty)
        #expect(config.hasRule("todos", in: .disable) == false)
        #expect(config.commandLineArguments == ["--wrap-collections", "before-first"])
        #expect(config.commandLineOnlyLines.isEmpty)
        #expect(config.gitHeaderLines.isEmpty)
        #expect(config.unmeasurableRules.isEmpty)
    }

    @Test("An option's earlier name counts as it does without the filtered section")
    func earlierName() {
        let config = SwiftFormatConfig.parse("""
        --wrap-elements after-first
        --wrap-collections before-first
        [Tests]
        --filter a
        --indent 2
        --disable todos
        """)
        #expect(config.commandLineArguments == ["--wrap-collections", "after-first"])
    }

    @MainActor
    @Test("A preset replaces the whole file, so no section is ignored any more")
    func preset() {
        let url = URL(fileURLWithPath: "/virtual/.swiftformat")
        let model = ConfigModel(reader: MockSourceFileReader(path: url.path, contents: "[A]\n--filter a"))
        model.load(from: url)
        #expect(model.ignoredSections == ["[A]"])
        model.apply(BuiltInPresets.standard)
        #expect(model.ignoredSections.isEmpty)
    }

    // MARK: - Editing

    @Test("A new line goes with the last ones that are for every file", arguments: [
        ("--self remove\n\n\n[A]\n--filter a", "--self remove\n--indent 3\n\n\n[A]\n--filter a"),
        ("--self remove\n# on A\n[A]\n--filter a", "--self remove\n--indent 3\n# on A\n[A]\n--filter a"),
        ("--self remove\n\n# on A\n# too\n[A]\n--filter a",
         "--self remove\n--indent 3\n\n# on A\n# too\n[A]\n--filter a"),
        ("--self remove\n[A]\n--filter a\n--indent \"2\" # on A",
         "--self remove\n--indent 3\n[A]\n--filter a\n--indent \"2\" # on A"),
        ("--self remove\n# mine\n\n[A]\n--filter a", "--self remove\n# mine\n--indent 3\n\n[A]\n--filter a"),
        ("[A]\n--filter a", "--indent 3\n[A]\n--filter a"),
        ("\n[A]\n--filter a", "--indent 3\n\n[A]\n--filter a"),
        ("# on A\n[A]\n--filter a", "--indent 3\n# on A\n[A]\n--filter a"),
        ("[A]\n--filter a\n[B]\n--self remove\n\n", "[A]\n--filter a\n[B]\n--self remove\n--indent 3\n\n"),
        ("[A]\n[B]\n--filter a", "[A]\n--indent 3\n[B]\n--filter a"),
        ("--self remove\n[A]\n# last", "--self remove\n[A]\n# last\n--indent 3"),
        ("--self remove\r\n\r\n[A]\r\n--filter a", "--self remove\r\n--indent 3\r\n\r\n[A]\r\n--filter a"),
    ])
    func placesNewLine(_ text: String, _ expected: String) {
        var config = SwiftFormatConfig.parse(text)
        config.setOption(key: "indent", value: "3")
        #expect(config.serialized() == expected)
        config.removeOption(key: "indent")
        #expect(config.serialized() == text)
    }

    @Test("A repeated list set back to its value is its lines again, and a section's stay its own")
    func repeatedList() {
        let text = "--acronyms ID\n--acronyms URL\n[A]\n--filter a\n--acronyms UUID"
        let baseline = SwiftFormatConfig.parse(text)
        var config = baseline
        config.setOption(key: "acronyms", value: "ID", baseline: baseline)
        #expect(config.serialized() == "--acronyms ID\n[A]\n--filter a\n--acronyms UUID")
        config.setOption(key: "acronyms", value: "ID,URL", baseline: baseline)
        #expect(config.serialized() == text)
    }

    /// Compares what the edits do to a file with what they do to its lines without the filtered
    /// sections, and what SwiftFormat reads in those sections before and after.
    @Test("Edits do the same as without the filtered sections, and leave those as they were")
    func editsOutsideSections() throws {
        var random = SplitMix64(seed: 43)
        for _ in 0..<500 {
            let (text, projectText) = Self.texts(using: &random)
            var config = SwiftFormatConfig.parse(text)
            var project = SwiftFormatConfig.parse(projectText)
            #expect(config.commandLineArguments == project.commandLineArguments, "\(text.debugDescription)")

            for _ in 0..<4 {
                let edit = Self.edit(using: &random)
                edit(&config)
                edit(&project)
                let edited = config.serialized()
                #expect(config.commandLineArguments == project.commandLineArguments, "\(edited.debugDescription)")
                let reread = SwiftFormatConfig.parse(edited)
                #expect(reread.commandLineArguments == config.commandLineArguments, "\(edited.debugDescription)")
                #expect(reread.ignoredSections == config.ignoredSections, "\(edited.debugDescription)")
                #expect(try Self.filteredSections(edited) == Self.filteredSections(text), "\(text.debugDescription)")
            }
        }
    }

    // MARK: - Helpers

    private static func filteredSections(_ text: String) throws -> [[String: String]] {
        try parseConfigFile(Data(text.utf8)).filter { $0["filter"] != nil }
    }

    /// A file with some sections, and the same one without those that have a filter.
    private static func texts(using random: inout SplitMix64) -> (String, String) {
        let shapes = [
            "", "  ", "# note", "--indent 2", "--indent \"4\" # wide", "--disable todos", "--enable isEmpty",
            "--disable todos, \\\n  braces # c", "--acronyms ID", "--acronyms URL", "--disable # none",
        ]
        func lines(_ random: inout SplitMix64) -> [String] {
            (0..<random.int(in: 0...4)).map { _ in random.pick(shapes) }
        }

        var all = lines(&random)
        var project = all
        for index in 0..<random.int(in: 0...3) {
            let header = random.pick(["[A\(index)]", " [A\(index)] # c", "[]"])
            if random.pick([true, false]) {
                all += [header] + lines(&random) + ["--filter a\(index)"] + lines(&random)
            } else {
                let section = [header] + lines(&random)
                all += section
                project += section
            }
        }
        return (all.joined(separator: "\n"), project.joined(separator: "\n"))
    }

    private static func edit(using random: inout SplitMix64) -> (inout SwiftFormatConfig) -> Void {
        let rule = random.pick(["todos", "braces", "isEmpty"])
        let value = random.pick(["2", "8", "ID"])
        let key = random.pick(["indent", "acronyms"])
        return random.pick([
            { $0.disableRule(rule) }, { $0.enableRule(rule) }, { $0.clearRuleOverride(rule) },
            { $0.setOption(key: key, value: value) }, { $0.removeOption(key: key) },
        ])
    }
}

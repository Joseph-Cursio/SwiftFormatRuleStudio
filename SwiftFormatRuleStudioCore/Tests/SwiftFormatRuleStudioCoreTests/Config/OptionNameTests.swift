//
//  OptionNameTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

/// Options and rules whose name in the file isn't the one SwiftFormat has for them now.
@Suite("Option and rule names")
struct OptionNameTests {
    // MARK: - Reading

    /// Fails when the linked SwiftFormat has other options with a hyphen than the list.
    @Test("The list is the options with a hyphen that a file can set")
    func listMatchesSwiftFormat() {
        #expect(Set(optionsArguments.filter { $0.contains("-") }) == OptionName.hyphenated)
    }

    @Test("Every option's older name and other case are read as SwiftFormat reads them")
    func readsEveryName() throws {
        for name in optionsArguments {
            let older = name.filter { $0 != "-" }
            for written in [name, older, name.uppercased(), older.capitalized] {
                let read = try preprocessArguments(["--\(written)", "a"], optionsArguments)
                #expect(read == [name: "a"])
                #expect(OptionName.current(for: written) == name)
            }
        }
    }

    /// The app passes a file's options on as arguments, where SwiftFormat knows more names.
    @Test("No older name is also one of an option for the command line")
    func noNameIsAmbiguous() {
        let commandLineOnly = Set(commandLineArguments).subtracting(optionsArguments)
        let names = Set(optionsArguments).union(commandLineOnly)
        #expect(Set(names.map { $0.filter { $0 != "-" } }).count == names.count)
    }

    @Test("SwiftFormat doesn't know a name with only some of its hyphens, so it's another one")
    func partlyHyphenated() {
        #expect(throws: (any Error).self) {
            try preprocessArguments(["--strip-unusedargs", "a"], optionsArguments)
        }
        let config = SwiftFormatConfig.parse("--strip-unusedargs always")
        #expect(config.options == ["strip-unusedargs": "always"])
    }

    @Test("Lists add up, whichever names their lines have")
    func addsUpLists() {
        #expect(SwiftFormatConfig.parse("--typemarks A\n--Type-Marks B").options == ["type-marks": "A,B"])
    }

    @Test("Options are passed on with their current name")
    func passesCurrentName() {
        let config = SwiftFormatConfig.parse("--swiftversion 6.0\n--Disable SemiColons")
        #expect(config.commandLineArguments == ["--swift-version", "6.0", "--disable", "SemiColons"])
    }

    @Test("Options for the command line are still left out in other spellings", arguments: [
        "--dryrun", "--Dry-Run", "--OUTPUT /tmp/a",
    ])
    func leavesOutCommandLineOptions(_ line: String) {
        let config = SwiftFormatConfig.parse(line)
        #expect(config.commandLineArguments.isEmpty)
        #expect(config.commandLineOnlyLines == [line])
    }

    // MARK: - Editing

    @Test("Setting an option replaces its lines, whichever names they have", arguments: [
        ("--maxwidth 100 # a\n--indent 2", "--max-width 90 # a\n--indent 2"),
        ("--maxwidth 100\n--max-width 120", "--max-width 90"),
        ("--max-width 120\n--MaxWidth 100", "--max-width 90"),
        ("--maxwidth \\\n  100 # a", "--max-width 90 # a"),
        ("--indent 2", "--indent 2\n--max-width 90"),
    ])
    func setsOption(_ text: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(text)
        config.setOption(key: "max-width", value: "90")
        #expect(config.serialized() == edited)
    }

    @Test("A rule's edits find it in any case, and keep the case of the others", arguments: [
        ("--disable SemiColons", ""),
        ("--Disable Todos,SEMICOLONS # a", "--disable Todos # a"),
        ("--disable semicolons,SemiColons,Todos", "--disable Todos"),
        ("--disable Todos, \\\n  SemiColons, \\\n  Indent", "--disable Todos, \\\n  Indent"),
        ("--enable SemiColons\n--disable Todos", "--disable Todos"),
    ])
    func clearsRule(_ text: String, _ edited: String) {
        var config = SwiftFormatConfig.parse(text)
        config.clearRuleOverride("semicolons")
        #expect(config.serialized() == edited)
    }

    @MainActor
    @Test("The switch of a rule in other letter case works both ways")
    func switchesRule() {
        let model = ConfigModel(reader: MockSourceFileReader(path: "/p/.swiftformat", contents: "--enable ISEMPTY\n"))
        model.load(from: URL(fileURLWithPath: "/p/.swiftformat"))
        #expect(model.isRuleEnabled("isEmpty", isOnByDefault: false))

        model.setRuleEnabled("isEmpty", enabled: false, isOnByDefault: false)
        #expect(model.isRuleEnabled("isEmpty", isOnByDefault: false) == false)
        #expect(model.editedText.contains("ISEMPTY") == false)
    }

    // MARK: - Against SwiftFormat

    @Test("SwiftFormat reads any file and edit with mixed names as the app does")
    func matchesSwiftFormat() throws {
        var random = SplitMix64(seed: 39)
        let options = ["max-width", "swift-version", "type-marks", "indent", "strip-unused-args", "lint-only"]
        let rules = ["semicolons", "todos", "isEmpty"]
        for _ in 0..<3_000 {
            let text = (0..<random.int(in: 1...6)).map { _ in
                if random.int(in: 0...2) == 0 {
                    let list = (0..<random.int(in: 1...3)).map { _ in Self.respell(random.pick(rules), &random) }
                    return "--\(Self.respell(random.pick(["enable", "disable"]), &random)) "
                        + list.joined(separator: ",")
                }
                return "--\(Self.respell(random.pick(options), &random)) \(random.pick(["a", "b", "c,d"]))"
            }.joined(separator: "\n")
            var config = SwiftFormatConfig.parse(text)
            try Self.expectSameReading(config, text)

            let option = random.pick(options)
            let rule = random.pick(rules)
            switch random.int(in: 0...4) {
            case 0: config.setOption(key: option, value: "z")
            case 1: config.removeOption(key: option)
            case 2: config.enableRule(rule)
            case 3: config.disableRule(rule)
            default: config.clearRuleOverride(rule)
            }
            let edited = config.serialized()
            #expect(SwiftFormatConfig.parse(edited).options == config.options, "\(text.debugDescription)")
            try Self.expectSameReading(config, edited)
        }
    }

    // MARK: - Helpers

    private static func expectSameReading(_ config: SwiftFormatConfig, _ text: String) throws {
        var read = try parseConfigFile(Data(text.utf8)).first ?? [:]
        let context = Comment(rawValue: text.debugDescription)
        for kind in [SwiftFormatConfig.RuleDirectiveKind.enable, .disable] {
            let rules = try parseRules(read.removeValue(forKey: kind.rawValue) ?? "", ignoreUnknown: false)
            for rule in ["semicolons", "todos", "isEmpty"] {
                #expect(config.hasRule(rule, in: kind) == rules.contains(rule), context)
            }
        }
        #expect(config.options == read, context)
    }

    private static func respell(_ name: String, _ random: inout SplitMix64) -> String {
        let spelled = random.int(in: 0...1) == 0 ? name.filter { $0 != "-" } : name
        return switch random.int(in: 0...3) {
        case 0: spelled.uppercased()
        case 1: spelled.capitalized
        default: spelled
        }
    }
}

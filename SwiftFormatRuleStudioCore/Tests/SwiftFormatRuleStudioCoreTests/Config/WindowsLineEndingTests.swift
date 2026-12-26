//
//  WindowsLineEndingTests.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport
import Testing

@Suite("Windows line endings")
struct WindowsLineEndingTests {
    @Test("Any edit gives the same file as with other line endings, but for those")
    func editsLikeAnyOther() {
        var random = SplitMix64(seed: 38)
        for _ in 0..<2_000 {
            let text = Self.text(using: &random)
            guard text.contains("\n") else { continue }
            var plain = SwiftFormatConfig.parse(text)
            var windows = SwiftFormatConfig.parse(Self.windows(text))
            #expect(windows.lines == plain.lines)
            for _ in 0..<4 {
                let edit = Self.edit(using: &random)
                edit(&plain)
                edit(&windows)
                #expect(windows.serialized() == Self.windows(plain.serialized()), "\(text.debugDescription)")
            }
        }
    }

    @Test("A file with both kinds of line endings is written back as it was", arguments: [
        "--indent 2\r\n--self remove\n", "\r\n\n", "--indent 2\n\r\n\r\n", "--indent 2\r",
        "--indent 2\r\n--self remove\r", "--indent 2\r\r\n", "\r", "\r\n",
    ])
    func mixedEndingsRoundTrip(_ text: String) {
        let config = SwiftFormatConfig.parse(text)
        #expect(config.serialized() == text)
        #expect(config.commandLineArguments.contains { $0.contains("\r") } == false)
    }

    @Test("In a file with both kinds, a new option goes above the blank lines at the end")
    func mixedEndingsBlankLines() {
        var config = SwiftFormatConfig.parse("# mine\n--indent 2\r\n\r\n")
        config.setOption(key: "self", value: "remove")
        #expect(config.serialized() == "# mine\n--indent 2\r\n--self remove\n\r\n")
    }

    @Test("A line that starts with a control character is left alone", arguments: [
        "\u{0C}--indent 2", "# a\n\r--indent 2",
    ])
    func controlCharacters(_ text: String) {
        let config = SwiftFormatConfig.parse(text)
        #expect(config.commandLineArguments.isEmpty)
        #expect(config.serialized() == text)
    }

    @MainActor
    @Test("The pending diff is the same as with other line endings")
    func diff() {
        func diff(_ text: String) -> [PreviewDiffLine] {
            let url = URL(fileURLWithPath: "/virtual/.swiftformat")
            let model = ConfigModel(reader: MockSourceFileReader(path: url.path, contents: text))
            model.load(from: url)
            model.setRuleEnabled("semicolons", enabled: false, isOnByDefault: true)
            model.setOption(key: "self", value: "remove")
            return model.diff
        }
        let text = "# mine\n--indent 4\n\n--disable todos\n"
        #expect(diff(Self.windows(text)) == diff(text))
    }

    // MARK: - Helpers

    private static func windows(_ text: String) -> String {
        text.replacingOccurrences(of: "\n", with: "\r\n")
    }

    private static func text(using random: inout SplitMix64) -> String {
        let shapes = [
            "", "  ", "# note", "--indent 2", "--indent \"4\" # wide", "--header \"a #b\"", "--disable todos",
            "--disable todos, \"braces\" # c", "--enable isEmpty", "--disable # none", "unknown",
        ]
        return (0..<random.int(in: 1...6)).map { _ in random.pick(shapes) }.joined(separator: "\n")
    }

    private static func edit(using random: inout SplitMix64) -> (inout SwiftFormatConfig) -> Void {
        let rule = random.pick(["todos", "braces", "isEmpty"])
        let value = random.pick(["2", "8", "a #b"])
        return random.pick([
            { $0.disableRule(rule) }, { $0.enableRule(rule) }, { $0.clearRuleOverride(rule) },
            { $0.setOption(key: "indent", value: value) }, { $0.removeOption(key: "indent") },
        ])
    }
}

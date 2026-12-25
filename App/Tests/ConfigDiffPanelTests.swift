//
//  ConfigDiffPanelTests.swift
//  SwiftFormatRuleStudioTests
//

@testable import SwiftFormatRuleStudio
import Testing

@Suite("ConfigDiffPanel")
@MainActor
struct ConfigDiffPanelTests {
    @Test("Lists the same lines whatever the line endings", arguments: ["\n", "\r\n"])
    func lines(_ lineEnding: String) {
        let text = ["--indent 2", "", "--self remove", ""].joined(separator: lineEnding)
        #expect(ConfigDiffPanel.lines(of: text) == ["--indent 2", "", "--self remove", ""])
        #expect(ConfigDiffPanel.lines(of: "").isEmpty)
    }
}

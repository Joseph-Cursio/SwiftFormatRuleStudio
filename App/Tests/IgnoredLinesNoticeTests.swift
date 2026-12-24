//
//  IgnoredLinesNoticeTests.swift
//  SwiftFormatRuleStudioTests
//

@testable import SwiftFormatRuleStudio
import Testing
import ViewInspector

@Suite("IgnoredLinesNotice")
@MainActor
struct IgnoredLinesNoticeTests {
    @Test("Lists each ignored line")
    func listsLines() throws {
        let view = IgnoredLinesNotice(reason: "not here.", lines: ["--output /tmp/a", "--lint"])
        let texts = try view.inspect().findAll(ViewType.Text.self).compactMap { try? $0.string() }
        #expect(texts.dropFirst() == ["--output /tmp/a", "--lint"])
        #expect(texts.first == "Ignored: not here.")
    }

    @Test("Shows only the first of many, and how many more there are")
    func limitsLines() throws {
        let view = IgnoredLinesNotice(reason: "not here.", lines: (1...200).map { "--output /tmp/\($0)" })
        let texts = try view.inspect().findAll(ViewType.Text.self).compactMap { try? $0.string() }
        #expect(texts.dropFirst() == [
            "--output /tmp/1", "--output /tmp/2", "--output /tmp/3", "--output /tmp/4", "and 196 more",
        ])
    }

    @Test("Shows nothing without any")
    func showsNothing() throws {
        let view = IgnoredLinesNotice(reason: "not here.", lines: [])
        #expect(try view.inspect().findAll(ViewType.Text.self).isEmpty)
    }
}

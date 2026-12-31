//
//  SaveFailureNoticeTests.swift
//  SwiftFormatRuleStudioTests
//

import Foundation
@testable import SwiftFormatRuleStudio
import SwiftFormatRuleStudioCore
import Testing
import ViewInspector

@Suite("SaveFailureNotice")
@MainActor
struct SaveFailureNoticeTests {
    /// A config with a rule turned on, in a folder that isn't there, so that a save fails.
    private func configThatCannotBeSaved() -> ConfigModel {
        let config = ConfigModel()
        config.load(from: URL(fileURLWithPath: "/does-not-exist-\(UUID().uuidString)/.swiftformat"))
        config.setRuleEnabled("isEmpty", enabled: true, isOnByDefault: false)
        return config
    }

    private func texts(for config: ConfigModel) throws -> [String] {
        try SaveFailureNotice(config: config).inspect()
            .findAll(ViewType.Text.self)
            .compactMap { try? $0.string() }
    }

    @Test("Says why the save failed, and where the change is")
    func showsReason() throws {
        let config = configThatCannotBeSaved()
        #expect(config.save() == false)
        let error = try #require(config.lastError)
        #expect(try texts(for: config) == [
            "Not saved: \(error)", "Your changes are in the Config tab, unsaved.",
        ])
    }

    @Test("Shows nothing before a save fails, or once the change is gone")
    func showsNothing() throws {
        let config = configThatCannotBeSaved()
        #expect(try texts(for: config).isEmpty)

        config.save()
        config.setRuleEnabled("isEmpty", enabled: false, isOnByDefault: false)
        #expect(try texts(for: config).isEmpty)
    }
}

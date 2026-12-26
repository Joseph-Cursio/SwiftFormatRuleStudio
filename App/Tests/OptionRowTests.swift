//
//  OptionRowTests.swift
//  SwiftFormatRuleStudioTests
//

@testable import SwiftFormatRuleStudio
import SwiftFormatRuleStudioCore
import Testing
import ViewInspector

@Suite("OptionRow")
@MainActor
struct OptionRowTests {
    @Test("Shows the option name and summary")
    func showsOptionDetails() throws {
        let option = FormatOption(name: "--indent", summary: "Number of spaces to indent", kind: .integer)
        let view = OptionRow(option: option, config: ConfigModel())

        let texts = try view.inspect().findAll(ViewType.Text.self).compactMap { try? $0.string() }
        #expect(texts.contains("--indent"))
        #expect(texts.contains("Number of spaces to indent"))
    }

    @Test("Names the rules the option tunes, or the others when shown under one of them")
    func usedBy() throws {
        let option = FormatOption(
            name: "--type-attributes",
            summary: "",
            ruleNames: ["extensionAttributes", "wrapAttributes"]
        )
        func texts(under rule: String?) throws -> [String] {
            let view = OptionRow(option: option, config: ConfigModel(), currentRuleName: rule)
            return try view.inspect().findAll(ViewType.Text.self).compactMap { try? $0.string() }
        }
        #expect(try texts(under: nil).contains("Used by extensionAttributes, wrapAttributes"))
        #expect(try texts(under: "wrapAttributes").contains("🔗 Shared — also drives extensionAttributes"))
    }

    @Test("Renders an (omitted)/true/false picker for a boolean option")
    func booleanEditor() throws {
        let option = FormatOption(
            name: "--allman",
            summary: "Allman braces",
            kind: .boolean,
            allowedValues: ["true", "false"],
            defaultValue: "false"
        )
        let view = OptionRow(option: option, config: ConfigModel())
        // Booleans are a 3-state Picker now (omitted / true / false), not a Toggle.
        _ = try view.inspect().find(ViewType.Picker.self)
    }
}

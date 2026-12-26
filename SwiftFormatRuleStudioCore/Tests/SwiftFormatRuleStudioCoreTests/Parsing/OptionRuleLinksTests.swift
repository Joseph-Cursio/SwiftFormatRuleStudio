//
//  OptionRuleLinksTests.swift
//  SwiftFormatRuleStudioCoreTests
//

@testable import SwiftFormatRuleStudioCore
import Testing

/// The links between options and rules that the catalog reads from SwiftFormat's bulk output,
/// checked against what SwiftFormat prints for each rule on its own.
@Suite("Links between options and rules")
struct OptionRuleLinksTests {
    @Test("The linked SwiftFormat's options name the rules that list them")
    func linkedSwiftFormat() async throws {
        try await Self.expectLinksMatch(SwiftFormatInProcessActor())
    }

    /// Skips when SwiftFormat isn't installed.
    @Test("The installed SwiftFormat's options name the rules that list them")
    func installedSwiftFormat() async throws {
        let cli = SwiftFormatCLIActor()
        guard await (try? cli.detectPath()) != nil else { return }
        try await Self.expectLinksMatch(cli)
    }

    @Test("A rule's options are sorted, and one option can tune several rules")
    func optionsOfARule() async throws {
        let options = try await CatalogLoader(cli: SwiftFormatInProcessActor(), cache: nil).loadCatalog().options
        #expect(options.tuning(rule: "redundantSelf").map(\.key) == ["self", "self-required"])
        #expect(options.tuning(rule: "does-not-exist").isEmpty)
        let shared = options.first { $0.key == "property-types" }
        #expect(shared?.ruleNames == ["propertyTypes", "redundantType"])
    }

    private static func expectLinksMatch(_ cli: any SwiftFormatCLIProtocol) async throws {
        let catalog = try await CatalogLoader(cli: cli, cache: nil).loadCatalog()
        #expect(catalog.options.count > 50)

        var expected: [String: Set<String>] = [:]
        for rule in catalog.rules {
            let info = RuleInfoParser.parse(try await cli.ruleInfoOutput(ruleName: rule.name))
            for option in info.relatedOptions {
                expected[option, default: []].insert(rule.name)
            }
        }
        for option in catalog.options {
            #expect(option.ruleNames.isEmpty == false, "\(option.name) tunes no rule")
            #expect(option.ruleNames == expected[option.name]?.sorted(), "mismatch for \(option.name)")
        }
    }
}

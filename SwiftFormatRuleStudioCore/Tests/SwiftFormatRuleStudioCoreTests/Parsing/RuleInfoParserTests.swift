//
//  RuleInfoParserTests.swift
//  SwiftFormatRuleStudioCoreTests
//

@testable import SwiftFormatRuleStudioCore
import Testing

@Suite("RuleInfoParser")
struct RuleInfoParserTests {
    // Captured verbatim from `swiftformat --ruleinfo andOperator` (0.61.1).
    static let andOperator = """


    andOperator

    Prefer comma over && in if, guard or while conditions.

    Examples:

    - if true && true {
    + if true, true {

    - guard true && true else {
    + guard true, true else {
    """

    // Captured verbatim from `swiftformat --ruleinfo redundantSelf` (0.61.1),
    // including the Options section and prose that follows the first example.
    static let redundantSelf = """


    redundantSelf

    Insert/remove explicit self where applicable.

    Options:

    --self             Explicit self: "insert", "remove" (default) or "init-only"
    --self-required    Comma-delimited list of functions / types with @autoclosure arguments

    Examples:

      func foobar(foo: Int, bar: Int) {
        self.foo = foo
        self.bar = bar
    -   self.baz = 42
      }

      func foobar(foo: Int, bar: Int) {
        self.foo = foo
        self.bar = bar
    +   baz = 42
      }

    In the rare case of functions with `@autoclosure` arguments, `self` may be
    required at the call site. Use --self-required to exclude them.

      init(foo: Int, bar: Int) {
    -   baz = 42
      }
    """

    @Test("Parses name, description and example for a simple rule")
    func parsesSimpleRule() {
        let info = RuleInfoParser.parse(Self.andOperator)

        #expect(info.name == "andOperator")
        #expect(info.ruleDescription == "Prefer comma over && in if, guard or while conditions.")
        #expect(info.relatedOptions.isEmpty)
        #expect(info.example == """
        - if true && true {
        + if true, true {

        - guard true && true else {
        + guard true, true else {
        """)
    }

    @Test("Parses related options under the Options section")
    func parsesRelatedOptions() {
        let info = RuleInfoParser.parse(Self.redundantSelf)

        #expect(info.name == "redundantSelf")
        #expect(info.ruleDescription == "Insert/remove explicit self where applicable.")
        #expect(info.relatedOptions == ["--self", "--self-required"])
    }

    @Test("Captures only the first example block, stopping at trailing prose")
    func stopsAtProse() {
        let info = RuleInfoParser.parse(Self.redundantSelf)

        #expect(info.example == """
          func foobar(foo: Int, bar: Int) {
            self.foo = foo
            self.bar = bar
        -   self.baz = 42
          }

          func foobar(foo: Int, bar: Int) {
            self.foo = foo
            self.bar = bar
        +   baz = 42
          }
        """)
        // The init(...) block after the prose must NOT be included.
        #expect(info.example?.contains("init(") == false)
    }

    @Test("Empty output is handled gracefully")
    func emptyOutput() {
        let info = RuleInfoParser.parse("")
        #expect(info.name.isEmpty)
        #expect(info.example == nil)
        #expect(info.relatedOptions.isEmpty)
    }

    // Two rule blocks as `swiftformat --ruleinfo` (no argument) concatenates them.
    static let bulk = """
    acronyms

    Capitalize acronyms when the first character is capitalized.

    Options:

    --acronyms         Acronyms to auto-capitalize. Defaults to "ID,URL,UUID"

    Examples:

    - let destinationUrl: URL
    + let destinationURL: URL

    andOperator

    Prefer comma over && in if, guard or while conditions.

    Examples:

    - if true && true {
    + if true, true {
    """

    @Test("Bulk descriptions map each rule to its one-line description")
    func bulkDescriptions() {
        let map = RuleInfoParser.descriptions(
            from: Self.bulk,
            knownRuleNames: ["acronyms", "andOperator"]
        )
        #expect(map["acronyms"] == "Capitalize acronyms when the first character is capitalized.")
        #expect(map["andOperator"] == "Prefer comma over && in if, guard or while conditions.")
        #expect(map.count == 2)
    }

    // The same two as 0.64.8 prints them, with whether each is on by default under its description.
    static let bulkWithMarkers = bulk
        .replacing("is capitalized.\n", with: "is capitalized.\n(disabled by default)\n")
        .replacing("while conditions.\n", with: "while conditions.\n(enabled by default)\n")

    @Test("Whether a rule is on by default isn't part of its description")
    func defaultMarkersAreLeftOut() {
        let map = RuleInfoParser.descriptions(
            from: Self.bulkWithMarkers,
            knownRuleNames: ["acronyms", "andOperator"]
        )
        #expect(map["acronyms"] == "Capitalize acronyms when the first character is capitalized.")
        #expect(map["andOperator"] == "Prefer comma over && in if, guard or while conditions.")

        let info = RuleInfoParser.parse(Self.bulkWithMarkers)
        #expect(info.ruleDescription == "Capitalize acronyms when the first character is capitalized.")
        #expect(info.relatedOptions == ["--acronyms"])
    }

    @Test("Why a rule is deprecated stays in its description")
    func deprecationIsKept() {
        let info = RuleInfoParser.parse("""

        sortedImports

        Sort import statements alphabetically.

        (deprecated: Renamed to `sortImports`.)
        """)
        #expect(info.ruleDescription
            == "Sort import statements alphabetically. (deprecated: Renamed to `sortImports`.)")
    }

    @Test("Bulk output maps each option to every rule that lists it, sorted")
    func bulkOptions() {
        let output = """
        wrapAttributes

        Wrap @attributes onto a separate line.

        Options:

        --func-attributes  Function @attributes: "preserve", "prev-line", or "same-line"
        --type-attributes  Type @attributes: "preserve", "prev-line", or "same-line"

        Examples:

        - @objc func foo() {}
        --not-an-option

        extensionAttributes

        Hoist common member attributes onto the extension.
        --mentioned in the description

        Options:

        --type-attributes  Type @attributes: "preserve", "prev-line", or "same-line"

        """
        let usage = RuleInfoParser.ruleNamesByOption(
            from: output,
            knownRuleNames: ["wrapAttributes", "extensionAttributes"]
        )
        #expect(usage == [
            "--func-attributes": ["wrapAttributes"],
            "--type-attributes": ["extensionAttributes", "wrapAttributes"],
        ])
    }
}

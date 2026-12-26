//
//  RuleInfoParser.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// The structured result of `swiftformat --ruleinfo <name>`.
public struct ParsedRuleInfo: Equatable, Sendable {
    /// The rule name echoed at the top of the output.
    public let name: String
    /// The rule's description blurb.
    public let ruleDescription: String
    /// Global options listed under the rule's `Options:` section, e.g. `["--self"]`.
    public let relatedOptions: [String]
    /// The first before/after example, in raw unified-diff form, or `nil`.
    public let example: String?

    public init(name: String, ruleDescription: String, relatedOptions: [String], example: String?) {
        self.name = name
        self.ruleDescription = ruleDescription
        self.relatedOptions = relatedOptions
        self.example = example
    }
}

/// Parses the output of `swiftformat --ruleinfo <name>`.
///
/// Output shape:
/// ```
///   <rule name>
///
///   <description...>
///
///   Options:           (optional)
///   --flag   blurb
///
///   Examples:
///   <unified-diff lines, possibly several blocks interleaved with prose>
/// ```
/// We capture the description, the option flags under `Options:`, and the
/// **first** contiguous example block (stopping at any following prose, which
/// SwiftFormat emits left-aligned and without diff markers).
public enum RuleInfoParser {
    private static let optionsHeader = "Options:"
    private static let examplesHeader = "Examples:"

    /// What newer versions of SwiftFormat, such as 0.64.8, print on a line of its own under the
    /// description. `--rules` says the same, so it isn't kept as part of the text.
    private static let defaultMarkers: Set<String> = ["(enabled by default)", "(disabled by default)"]

    /// Parses the bulk `swiftformat --ruleinfo` output (every rule, no argument)
    /// into a `ruleName → description` map. A rule's description is the first
    /// non-blank line(s) after its name, up to the next blank line or
    /// `Options:` / `Examples:`.
    /// `knownRuleNames` disambiguates header lines from prose.
    public static func descriptions(
        from bulkOutput: String,
        knownRuleNames: Set<String>
    ) -> [String: String] {
        var result: [String: String] = [:]
        for block in blocks(in: bulkOutput, knownRuleNames: knownRuleNames) {
            let description = block.lines
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .drop(while: \.isEmpty)
                .prefix { !$0.isEmpty && $0 != optionsHeader && $0 != examplesHeader }
                .filter { !defaultMarkers.contains($0) }
            if !description.isEmpty {
                result[block.ruleName] = description.joined(separator: " ")
            }
        }
        return result
    }

    /// Parses the same bulk output into the rules that list each option, sorted, by
    /// the option's flag: `["--self": ["redundantSelf"]]`.
    public static func ruleNamesByOption(
        from bulkOutput: String,
        knownRuleNames: Set<String>
    ) -> [String: [String]] {
        var result: [String: Set<String>] = [:]
        for block in blocks(in: bulkOutput, knownRuleNames: knownRuleNames) {
            var accumulator = SectionAccumulator()
            block.lines.forEach { accumulator.consume($0) }
            for option in accumulator.relatedOptions {
                result[option, default: []].insert(block.ruleName)
            }
        }
        return result.mapValues { $0.sorted() }
    }

    /// Splits the bulk output at each rule's name, which is left-aligned on a line of its own.
    private static func blocks(
        in bulkOutput: String,
        knownRuleNames: Set<String>
    ) -> [(ruleName: String, lines: [String])] {
        var blocks: [(ruleName: String, lines: [String])] = []
        for line in bulkOutput.components(separatedBy: "\n") {
            if knownRuleNames.contains(line) {
                blocks.append((ruleName: line, lines: []))
            } else if !blocks.isEmpty {
                blocks[blocks.count - 1].lines.append(line)
            }
        }
        return blocks
    }

    /// Parses `swiftformat --ruleinfo <name>` output into a `ParsedRuleInfo`.
    public static func parse(_ output: String) -> ParsedRuleInfo {
        let lines = output.components(separatedBy: "\n")

        guard let nameIndex = lines.firstIndex(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) else {
            return ParsedRuleInfo(name: "", ruleDescription: "", relatedOptions: [], example: nil)
        }
        let name = lines[nameIndex].trimmingCharacters(in: .whitespaces)

        var accumulator = SectionAccumulator()
        for line in lines[(nameIndex + 1)...] {
            accumulator.consume(line)
        }

        let example = trimBlankEdges(accumulator.exampleLines)
        return ParsedRuleInfo(
            name: name,
            ruleDescription: accumulator.descriptionLines.joined(separator: " "),
            relatedOptions: accumulator.relatedOptions,
            example: example.isEmpty ? nil : example
        )
    }

    /// The part of a `--ruleinfo` block a line belongs to.
    private enum Section { case description, options, examples, done }

    /// Walks the lines after the rule name, routing each to the active section.
    private struct SectionAccumulator {
        var section: Section = .description
        var exampleStarted = false
        var descriptionLines: [String] = []
        var relatedOptions: [String] = []
        var exampleLines: [String] = []

        mutating func consume(_ line: String) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == RuleInfoParser.optionsHeader {
                section = .options
                return
            }
            if trimmed == RuleInfoParser.examplesHeader {
                section = .examples
                return
            }
            switch section {
            case .description: appendDescription(trimmed)
            case .options: appendOption(trimmed)
            case .examples: appendExample(line, trimmed: trimmed)
            case .done: break
            }
        }

        private mutating func appendDescription(_ trimmed: String) {
            if !trimmed.isEmpty, !RuleInfoParser.defaultMarkers.contains(trimmed) {
                descriptionLines.append(trimmed)
            }
        }

        private mutating func appendOption(_ trimmed: String) {
            if trimmed.hasPrefix("--"), let flag = trimmed.split(separator: " ").first {
                relatedOptions.append(String(flag))
            }
        }

        private mutating func appendExample(_ line: String, trimmed: String) {
            if RuleInfoParser.exampleEnded(at: line, trimmed: trimmed, started: exampleStarted) {
                section = .done // stop collecting; ignore trailing prose/blocks
                return
            }
            if !trimmed.isEmpty {
                exampleStarted = true
            }
            if exampleStarted {
                exampleLines.append(line)
            }
        }
    }

    /// An example block ends at the first non-blank line that is neither a diff
    /// line (`+`/`-`) nor indented code — i.e. left-aligned prose.
    static func exampleEnded(at line: String, trimmed: String, started: Bool) -> Bool {
        guard started, !trimmed.isEmpty else { return false }
        let isDiff = line.hasPrefix("+") || line.hasPrefix("-")
        let isIndented = line.first == " " || line.first == "\t"
        return !(isDiff || isIndented)
    }

    private static func trimBlankEdges(_ lines: [String]) -> String {
        var slice = lines[...]
        while slice.first?.trimmingCharacters(in: .whitespaces).isEmpty == true {
            slice = slice.dropFirst()
        }
        while slice.last?.trimmingCharacters(in: .whitespaces).isEmpty == true {
            slice = slice.dropLast()
        }
        return slice.joined(separator: "\n")
    }
}

//
//  SwiftFormatConfig.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// A parsed `.swiftformat` configuration.
///
/// `.swiftformat` is a flat list of CLI arguments (NOT YAML): one directive per
/// line, `#` comments, and `--enable`/`--disable`/`--rules` taking comma lists.
/// A directive goes on in the next line after a backslash. It is still one ``Line``.
///
/// The model preserves the original line order, comments, blanks, and unknown
/// lines, and keeps each directive's raw text — so unedited lines serialize
/// byte-for-byte and edits produce minimal diffs (the "comment preservation,
/// minimal-override" pattern, without Yams).
///
/// Values and rule names are what SwiftFormat reads: without the quotes around them or a comment
/// after them, which only the raw text has.
///
/// **Every line shape is preserved, whitespace-only ones included.** That was not always true:
/// until 2026-08-12 a line of spaces parsed to a payload-less `.blank` and serialized as the
/// empty string, so `serialized(parse(s)) == s` was false for any input containing one. `.blank`
/// now carries its raw text like every other case.
public struct SwiftFormatConfig: Equatable, Sendable {
    public enum RuleDirectiveKind: String, Sendable, Equatable, CaseIterable {
        case enable
        case disable
        case rules
    }

    public enum Line: Equatable, Sendable {
        /// An empty or whitespace-only line, carrying its raw text.
        ///
        /// The payload exists so a line of spaces survives a round trip. Classification is by
        /// TRIMMED content — `"   "` is blank — but the original text is what serializes, which
        /// is the same rule every other case already followed.
        case blank(String)
        case comment(String)                                   // raw line, incl. leading '#'
        case option(key: String, value: String, raw: String)   // key has no leading '--'
        case ruleDirective(kind: RuleDirectiveKind, rules: [String], raw: String)
        case unknown(String)                                   // unrecognized raw line

        /// The text this line serializes to.
        var rendered: String {
            switch self {
            case .blank(let raw): raw
            case .comment(let raw): raw
            case .option(_, _, let raw): raw
            case .ruleDirective(_, _, let raw): raw
            case .unknown(let raw): raw
            }
        }

        /// Whether the line is visually empty, whatever whitespace it holds.
        ///
        /// Callers that mean "is there content here" must ask this rather than compare against
        /// `.blank`, which no longer denotes a single value. `SwiftFormatConfig+Editing` places a
        /// new directive after the last non-blank line and would otherwise start treating a line
        /// of spaces as content.
        var isBlank: Bool {
            if case .blank = self { return true }
            return false
        }

        var isBlankOrComment: Bool {
            if case .comment = self { return true }
            return isBlank
        }

        /// Whether the line sets the option.
        func isOption(_ key: String) -> Bool {
            if case .option(key, _, _) = self { return true }
            return false
        }

        /// The arguments the line stands for: none, or an option and its value. One without a
        /// value has an empty one, as SwiftFormat would keep an earlier line's value otherwise.
        var arguments: [String] {
            switch self {
            case let .option(key, value, _):
                ["--\(key)", value]

            case let .ruleDirective(kind, rules, _) where !rules.isEmpty:
                ["--\(kind.rawValue)", rules.joined(separator: ",")]

            case .blank, .comment, .unknown, .ruleDirective:
                []
            }
        }

        /// Whether SwiftFormat would read an option meant only for its command line in the
        /// line. That can be its value: SwiftFormat takes `--header -o` as `--output` too.
        var isCommandLineOnly: Bool {
            arguments.contains(where: CommandLineOnlyOption.matches)
        }

        /// Whether SwiftFormat could run `git` for the line.
        var needsGit: Bool {
            guard case let .option(key, value, _) = self else { return false }
            return GitHeaderPlaceholder.isIn(option: key, value: value)
        }

        /// The arguments to pass to SwiftFormat for the line: none for one that is only for the
        /// command line, and a header left alone for one that needs `git`. Passing nothing for
        /// that would let an earlier `--header` line count again.
        var passedArguments: [String] {
            if isCommandLineOnly { return [] }
            return needsGit ? ["--header", "ignore"] : arguments
        }

        /// A line that sets an option. It keeps the comments of the lines it replaces, if there are
        /// any, and the quotes around the first one's value.
        static func makeOption(key: String, value: String, replacing oldRaws: [String] = []) -> Self {
            .option(key: key, value: value, raw: makeRaw(name: key, value: value, replacing: oldRaws))
        }

        /// A line with a list of rules. It keeps the same of the line it replaces as `makeOption`.
        /// A list on several lines stays on them.
        static func makeRuleDirective(
            kind: RuleDirectiveKind,
            rules: [String],
            replacing oldRaw: String = ""
        ) -> Self {
            if let line = makeContinuedList(kind: kind, rules: rules, replacing: oldRaw) { return line }
            let list = rules.joined(separator: ",")
            return .ruleDirective(
                kind: kind,
                rules: rules,
                raw: makeRaw(name: kind.rawValue, value: list, replacing: [oldRaw])
            )
        }

        private static func makeContinuedList(
            kind: RuleDirectiveKind,
            rules: [String],
            replacing oldRaw: String
        ) -> Self? {
            guard !rules.isEmpty, var list = ContinuedRuleList(oldRaw),
                  case let .ruleDirective(_, oldRules, _) = SwiftFormatConfig.parseLine(oldRaw) else { return nil }
            for rule in Set(oldRules).subtracting(rules) { list.remove(rule) }
            for rule in rules where !oldRules.contains(rule) { list.add(rule) }

            // The list may be followed by a comment that was on the line of a removed rule.
            let edited = SwiftFormatConfig.parse(list.raw).lines
            guard case .ruleDirective(kind, rules, _) = edited.first,
                  edited.dropFirst().allSatisfy(\.isBlankOrComment),
                  !ConfigLineSyntax.goesOn(list.raw) else { return nil }
            return .ruleDirective(kind: kind, rules: rules, raw: list.raw)
        }

        private static func makeRaw(name: String, value: String, replacing oldRaws: [String]) -> String {
            let oldDirective = ConfigLineSyntax.directive(in: oldRaws.first ?? "")
            let ending = ConfigLineSyntax.ending(of: oldRaws)
            if value.isEmpty { return "--\(name)\(ending)" }
            let wasQuoted = SwiftFormatConfig.nameAndText(of: oldDirective).text.hasPrefix("\"")
            return "--\(name) \(ConfigLineSyntax.text(for: value, prefersQuotes: wasQuoted))\(ending)"
        }
    }

    public var lines: [Line]

    /// What separates the lines: `"\r\n"` in a file where every line break is a Windows one, and
    /// `"\n"` in any other. In a file with both kinds, the carriage returns are in the lines' text.
    public internal(set) var lineEnding = "\n"

    public init(lines: [Line] = []) {
        self.lines = lines
    }

    // MARK: - Parsing

    public static func parse(_ text: String) -> Self {
        let textLines = text.components(separatedBy: "\n")
        let hasWindowsEndings = textLines.count > 1 && textLines.dropLast().allSatisfy { $0.hasSuffix("\r") }
        var rawLines = ConfigLineSyntax.directives(in: textLines)
        if hasWindowsEndings {
            rawLines = rawLines.dropLast().map { String($0.dropLast()) } + rawLines.suffix(1)
        }
        var config = Self(lines: rawLines.map(parseLine))
        if hasWindowsEndings { config.lineEnding = "\r\n" }
        return config
    }

    static func parseLine(_ raw: String) -> Line {
        // A blank line may have a carriage return, in a file with both kinds of line endings.
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .blank(raw) }
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("#") { return .comment(raw) }
        let directive = ConfigLineSyntax.directive(in: raw)
        guard directive.hasPrefix("--") else { return .unknown(raw) }

        let (key, text) = nameAndText(of: directive)
        let value = ConfigLineSyntax.value(of: text)
        if let kind = RuleDirectiveKind(rawValue: key) {
            let rules = value
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            return .ruleDirective(kind: kind, rules: rules, raw: raw)
        }
        return .option(key: key, value: value, raw: raw)
    }

    /// The name in a directive, without its `--`, and the text after it, as written.
    private static func nameAndText(of directive: String) -> (name: String, text: String) {
        let body = directive.dropFirst(2)
        let nameEnd = body.firstIndex { $0 == " " || $0 == "\t" } ?? body.endIndex
        return (String(body[..<nameEnd]), body[nameEnd...].trimmingCharacters(in: .whitespaces))
    }

    // MARK: - Serializing

    /// The `.swiftformat` text.
    ///
    /// **Round-trips unedited content exactly**: `serialized(parse(s)) == s` for every `s`,
    /// including input with whitespace-only lines. Both that and the weaker normal-form law
    /// (`serialized(parse(·))` is a fixed point) are stated over generated input in
    /// `SwiftFormatConfigNormalFormPropertyTests`.
    ///
    /// The unrestricted claim is new. It held only on inputs without a whitespace-only line
    /// until `.blank` gained its raw payload, and the qualified version of this sentence is
    /// what the property suite was originally written against — see that suite's header for
    /// which of its laws changed meaning as a result.
    public func serialized() -> String {
        lines.map(\.rendered).joined(separator: lineEnding)
    }

    // MARK: - Semantic view

    /// Effective option values (`--indent 4` → `["indent": "4"]`). Later lines win, except that
    /// the lines of a list whose order doesn't matter add up, as they do in SwiftFormat.
    public var options: [String: String] {
        var values: [String: [String]] = [:]
        for case let .option(key, value, _) in lines {
            values[key, default: []].append(value)
        }
        return values.reduce(into: [:]) { result, option in
            result[option.key] = RepeatedListOption.value(of: option.key, in: option.value)
        }
    }

    /// Rules explicitly disabled via `--disable`.
    public var disabledRules: Set<String> {
        rules(for: .disable)
    }

    /// Opt-in rules explicitly enabled via `--enable`.
    public var enabledRules: Set<String> {
        rules(for: .enable)
    }

    /// The `--rules` allowlist (only these run), from all its lines, or `nil` if not used.
    public var explicitRules: [String]? {
        var result: [String]?
        for case let .ruleDirective(.rules, rules, _) in lines {
            result = (result ?? []) + rules
        }
        return result
    }

    /// The config as `swiftformat` CLI arguments, e.g.
    /// `["--indent", "4", "--disable", "redundantSelf"]`. Lets the live preview
    /// run against the edited (unsaved) config without writing a temp file.
    ///
    /// Leaves out ``commandLineOnlyLines``, and has `--header ignore` for ``gitHeaderLines``.
    public var commandLineArguments: [String] {
        lines.flatMap(\.passedArguments)
    }

    /// The arguments to run `rule` alone, with those of the options in `keys` that the config
    /// sets. The rest stay at SwiftFormat's defaults.
    public func commandLineArguments(forRule rule: String, optionKeys keys: [String]) -> [String] {
        let optionLines = keys.compactMap { key in
            options[key].map { Line.makeOption(key: key, value: $0) }
        }
        return ["--rules", rule] + optionLines.flatMap(\.passedArguments)
    }

    /// The lines that aren't passed on, though they stay in the file, because SwiftFormat would
    /// read an option meant only for its command line in them. Some of those name a file to
    /// overwrite, such as `--output`.
    ///
    /// SwiftFormat refuses a file that sets such an option. One whose value only looks like
    /// such an option, as in `--header --lint`, it may accept.
    public var commandLineOnlyLines: [String] {
        trimmedLines(where: \.isCommandLineOnly)
    }

    /// The lines that aren't passed on, though they stay in the file, because SwiftFormat would
    /// run `git` to fill in their header, such as `--header "Created by {author}"`.
    public var gitHeaderLines: [String] {
        trimmedLines { $0.needsGit && !$0.isCommandLineOnly }
    }

    /// The rules whose effect on a project the app can't tell, as it doesn't pass on what they
    /// need: `fileHeader`, if there are ``gitHeaderLines``.
    public var unmeasurableRules: Set<String> {
        gitHeaderLines.isEmpty ? [] : ["fileHeader"]
    }

    private func trimmedLines(where isIncluded: (Line) -> Bool) -> [String] {
        lines.filter(isIncluded).map { line in
            let raw = line.rendered
            // One on several lines goes on one, without its comments, to be listed with the others.
            return raw.contains("\n") ? ConfigLineSyntax.directive(in: raw)
                : raw.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func rules(for kind: RuleDirectiveKind) -> Set<String> {
        var result: Set<String> = []
        for case let .ruleDirective(lineKind, rules, _) in lines where lineKind == kind {
            result.formUnion(rules)
        }
        return result
    }
}

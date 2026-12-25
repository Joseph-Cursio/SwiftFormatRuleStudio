//
//  ContinuedRuleList.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// Edits a list of rules that is on several lines, and leaves the lines and comments as they are.
///
/// The result may not be the list that was asked for, as when a rule's name is itself on two lines.
/// So the caller has to read it back.
nonisolated struct ContinuedRuleList {
    private var lines: [String]

    var raw: String { lines.joined(separator: "\n") }

    /// Nothing for a list on one line.
    init?(_ raw: String) {
        lines = raw.components(separatedBy: "\n")
        if lines.count < 2 { return nil }
    }

    /// Adds the rule after the last one, on the same line.
    mutating func add(_ rule: String) {
        guard let index = lastContentIndex else { return }
        editDirective(at: index) { directive in
            var tail = Self.removeContinuation(from: &directive)
            if directive.hasSuffix("\"") { tail = String(directive.removeLast()) + tail }
            directive += (directive.hasSuffix(",") ? " " : ",") + rule + tail
        }
    }

    /// Removes the rule, and its line if nothing else is on it. A comment on that line stays.
    mutating func remove(_ rule: String) {
        let oldLast = lastContentIndex.map { lines[$0] }
        for index in lines.indices.reversed() where lines[index].contains(rule) && hasContent(at: index) {
            let indentation = lines[index].prefix { $0 == " " || $0 == "\t" }
            let comment = ConfigLineSyntax.splitLines(lines)[index].ending.trimmingCharacters(in: .whitespaces)
            editDirective(at: index) { Self.remove(rule, from: &$0) }
            if !hasContent(at: index) {
                lines.replaceSubrange(index...index, with: comment.hasPrefix("#") ? [indentation + comment] : [])
            }
        }

        // If the list now ends in an earlier line, that one no longer goes on.
        guard let last = lastContentIndex, let oldLast, !lines[last...].contains(where: Self.isBlank) else { return }
        if lines[last] != oldLast {
            editDirective(at: last) { directive in
                if !Self.removeContinuation(from: &directive).isEmpty, directive.hasSuffix(",") {
                    directive.removeLast()
                }
            }
        }
    }

    // MARK: - Lines

    private var lastContentIndex: Int? {
        lines.indices.last(where: hasContent)
    }

    private static func isBlank(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Whether the line has more than a comment and the backslash at its end.
    private func hasContent(at index: Int) -> Bool {
        !["", "\\"].contains(ConfigLineSyntax.splitLines(lines)[index].directive)
    }

    /// Changes the part of the line that isn't its indentation or its comment.
    private mutating func editDirective(at index: Int, _ edit: (inout String) -> Void) {
        var directive = ConfigLineSyntax.splitLines(lines)[index].directive
        guard let range = lines[index].range(of: directive) else { return }
        edit(&directive)
        lines[index].replaceSubrange(range, with: directive)
    }

    // MARK: - Directives

    /// Removes the backslash at the end and the spaces before it, and returns them.
    private static func removeContinuation(from directive: inout String) -> String {
        guard directive.hasSuffix("\\") else { return "" }
        let spaces = directive.dropLast().reversed().prefix { $0 == " " || $0 == "\t" }
        directive.removeLast(spaces.count + 1)
        return String(spaces.reversed()) + "\\"
    }

    /// Removes the rule wherever it is in the directive, with the comma after it or else before it.
    private static func remove(_ rule: String, from directive: inout String) {
        let name = NSRegularExpression.escapedPattern(for: rule)
        let word = #"(?<![\w-])"# + name + #"(?![\w-])"#
        for pattern in [word + #"[ \t]*,[ \t]*"#, #"[ \t]*,[ \t]*"# + word, word] {
            directive = directive.replacingOccurrences(of: pattern, with: "", options: .regularExpression)
        }
    }
}

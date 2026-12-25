//
//  ConfigLineSyntax+Continuation.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// Directives that go on in the next line, after a backslash.
///
/// Here, a directive's raw text has all of its lines, with the line breaks between them.
nonisolated extension ConfigLineSyntax {
    /// Joins lines as SwiftFormat does. It leaves out the backslash, comments, and the spaces around
    /// each line. A line with only a comment doesn't end the directive, but a blank one does.
    private struct JoinedLines {
        private(set) var text: String

        var goesOn: Bool { text.hasSuffix("\\") }

        init(_ line: String) {
            text = ConfigLineSyntax.split(line).directive
            endLine(line)
        }

        mutating func append(_ line: String) {
            if !line.trimmingCharacters(in: .whitespaces).hasPrefix("#") {
                text = text.dropLast() + ConfigLineSyntax.split(line).directive
            }
            endLine(line)
        }

        /// SwiftFormat takes a Windows line ending for two line breaks, with an empty line between
        /// them. So that is what the directive goes on with, and it usually ends there.
        private mutating func endLine(_ line: String) {
            if line.hasSuffix("\r"), goesOn { text.removeLast() }
        }
    }

    /// The raw text of each directive, comment and blank line in the lines of a file.
    static func directives(in lines: [String]) -> [String] {
        var result: [String] = []
        var remaining = lines[...]
        while let first = remaining.popFirst() {
            var joined = JoinedLines(first)
            var raw = [first]
            while joined.goesOn, let next = remaining.popFirst() {
                joined.append(next)
                raw.append(next)
            }
            result.append(raw.joined(separator: "\n"))
        }
        return result
    }

    /// The directive in `raw` on one line, without its comments.
    ///
    /// A backslash at the end of a file, which SwiftFormat refuses, is left out too.
    static func directive(in raw: String) -> String {
        let joined = joinedText(of: raw)
        let text = joined.hasSuffix("\\") ? String(joined.dropLast()) : joined
        // Only when joined can a quote on one line end one from the line before.
        return split(text).directive
    }

    /// Splits each line of a directive as `split` does.
    ///
    /// A comment after a quote that began on an earlier line only shows when the lines are joined.
    static func splitLines(_ lines: [String]) -> [(directive: String, ending: String)] {
        var before = ""
        return lines.map { line in
            var (directive, ending) = split(line)
            let joined = before + directive
            let comment = String(directive.suffix(split(joined).ending.count))
            before = joined.hasSuffix("\\") ? String(joined.dropLast()) : joined
            directive.removeLast(comment.count)
            return (directive, comment + ending)
        }
    }

    /// Whether the directive would go on in a line that is added after it.
    static func goesOn(_ raw: String) -> Bool {
        joinedText(of: raw).hasSuffix("\\")
    }

    /// What to put after a directive that replaces those in `raws`: what `ending(of:)` gives for the
    /// first, with the comments of the others after its own.
    static func ending(of raws: [String]) -> String {
        guard let first = raws.first else { return "" }
        let ending = ending(of: first)
        let comment = ending.prefix { !$0.isNewline }
        return comment + raws.dropFirst().map(comments).joined() + ending.dropFirst(comment.count)
    }

    /// What to put after a directive that replaces the one in `raw`: its comments, all on one line,
    /// and a blank line that ended it.
    static func ending(of raw: String) -> String {
        let lines = raw.components(separatedBy: "\n")
        guard let last = lines.last, lines.count > 1 else { return split(raw).ending }

        let comments = comments(in: raw)
        if last.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let hasWindowsEnding = lines[lines.count - 2].hasSuffix("\r")
            return comments + (hasWindowsEnding ? "\r\n" : "\n") + last
        }
        return comments + (last.hasSuffix("\r") ? "\r" : "")
    }

    /// The comments of a directive, all on one line, with a space before each.
    private static func comments(in raw: String) -> String {
        splitLines(raw.components(separatedBy: "\n"))
            .map { $0.ending.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { " \($0)" }
            .joined()
    }

    private static func joinedText(of raw: String) -> String {
        var lines = raw.components(separatedBy: "\n")[...]
        var joined = JoinedLines(lines.removeFirst())
        while joined.goesOn, let next = lines.popFirst() { joined.append(next) }
        return joined.text
    }
}

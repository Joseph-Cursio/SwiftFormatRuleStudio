//
//  ConfigLineSyntax.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// How SwiftFormat reads the quotes, backslashes and comments on a line of a `.swiftformat` file.
///
/// It follows SwiftFormat 0.62.1's `parseConfigFile`, which can't be asked for the value alone. A
/// test compares the two.
///
/// SwiftFormat joins a line that ends in a backslash to the next. The other file has that part.
nonisolated enum ConfigLineSyntax {
    /// The line without the spaces around it and what comes after it: its comment as written, with
    /// the spaces before it, and the carriage return of a Windows line ending.
    ///
    /// A `#` in quotes or after a backslash starts no comment.
    static func split(_ line: String) -> (directive: String, ending: String) {
        guard let commentStart = commentStart(in: line) else {
            let ending = line.hasSuffix("\r") ? "\r" : ""
            return (line.dropLast(ending.count).trimmingCharacters(in: .whitespaces), ending)
        }
        let content = line[..<commentStart]
        let gap = content.reversed().prefix { $0 == " " || $0 == "\t" }.count
        return (
            content.trimmingCharacters(in: .whitespaces),
            String(line[content.index(content.endIndex, offsetBy: -gap)...])
        )
    }

    private static func commentStart(in line: String) -> String.Index? {
        var isQuoted = false
        var isEscaped = false
        for index in line.indices {
            switch line[index] {
            case _ where isEscaped: isEscaped = false
            case "\\": isEscaped = true
            case "\"": isQuoted.toggle()
            case "#" where !isQuoted: return index
            default: break
            }
        }
        return nil
    }

    /// The value that SwiftFormat reads in `text`, the part of a directive after its name.
    ///
    /// Quotes and spaces both separate words, which it joins with one space. So `Acme "Inc" Co`
    /// is `Acme Inc Co`, and only quotes keep two spaces in a row.
    static func value(of text: String) -> String {
        var words: [String] = []
        var word = ""
        var isQuoted = false
        var isEscaped = false

        func endWord() {
            if !word.isEmpty { words.append(word) }
            word = ""
        }

        // `\n` stands for a line break in a header, so its backslash escapes nothing.
        for scalar in text.replacingOccurrences(of: "\\n", with: "\n").unicodeScalars {
            if isEscaped {
                // In quotes, a backslash only escapes a quote. Before anything else it is itself.
                if isQuoted, scalar != "\"" { word.append("\\") }
                word.unicodeScalars.append(scalar)
                isEscaped = false
            } else if scalar == "\\" {
                isEscaped = true
            } else if scalar == "\"" {
                if isQuoted { endWord() }
                isQuoted.toggle()
            } else if scalar == " ", !isQuoted {
                endWord()
            } else {
                word.unicodeScalars.append(scalar)
            }
        }
        endWord()
        return words.joined(separator: " ").replacingOccurrences(of: "\n", with: "\\n")
    }

    /// The text to write for `value`, which SwiftFormat reads back as that value.
    ///
    /// That is the value itself, unless it has a `#`, a quote or anything else that would read
    /// differently, or `prefersQuotes` is set. Then it goes in quotes.
    static func text(for value: String, prefersQuotes: Bool = false) -> String {
        let quoted = "\"\(value.replacingOccurrences(of: "\"", with: "\\\""))\""
        let candidates = prefersQuotes ? [quoted, value] : [value, quoted]
        if let text = candidates.first(where: { readsBack($0, as: value) }) { return text }

        // Quotes can't hold a backslash before a quote.
        let escaped = value.reduce(into: "") { text, character in
            if "\\\"# ".contains(character) { text.append("\\") }
            text.append(character)
        }
        // With a backslash at its end, the directive would go on in the next line.
        return escaped.hasSuffix("\\") ? escaped + "\"\"" : escaped
    }

    private static func readsBack(_ text: String, as value: String) -> Bool {
        commentStart(in: text) == nil && self.value(of: text) == value
    }
}

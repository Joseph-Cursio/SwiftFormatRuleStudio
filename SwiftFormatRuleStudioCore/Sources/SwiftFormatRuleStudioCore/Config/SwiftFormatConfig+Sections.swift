//
//  SwiftFormatConfig+Sections.swift
//  SwiftFormatRuleStudio
//

/// Sections, which a line such as `[Tests]` starts.
///
/// One with a `--filter` has settings for the files it matches, on top of the project's. The app has
/// one set of settings for every file, so it neither reads such a section nor edits it. One without
/// a `--filter` is for every file, like the lines above the first section.
///
/// This is what SwiftFormat's README says, and what it does since 0.64.5. Before that, it applied a
/// section to every file, whatever its `--filter`, unless the file was given with `--config`.
extension SwiftFormatConfig {
    /// The lines that are for the whole project: all but those of sections with a `--filter`.
    var projectLines: [Line] {
        // The Config tab asks for these for every rule and option it draws, and few files have sections.
        guard lines.contains(where: \.startsSection) else { return lines }
        return zip(lines, areProjectLines).filter(\.1).map(\.0)
    }

    /// The first line of each section that the app ignores, as it's only for some of the files.
    public var ignoredSections: [String] {
        sections.filter(isFiltered).map { Self.trimmedText(of: lines[$0.lowerBound]) }
    }

    /// Whether each of the lines is for the whole project.
    var areProjectLines: [Bool] {
        sections.flatMap { section in
            Array(repeating: !isFiltered(section), count: section.count)
        }
    }

    /// The lines with `directive` added to those for the whole project.
    ///
    /// It goes after the last of them that isn't blank, so it doesn't land below trailing blank lines
    /// (which keeps a tidy file). It also goes above a comment on the next section.
    func appendingDirective(_ directive: Line) -> [Line] {
        let section = sections.last { !isFiltered($0) } ?? 0..<0
        var ownLines = lines[section]
        let isLastSection = section.upperBound == lines.endIndex
        if !isLastSection {
            while case .comment = ownLines.last { ownLines.removeLast() }
        }

        let lastContent = ownLines.lastIndex { !$0.isBlank }
        var result = lines
        result.insert(directive, at: lastContent.map { $0 + 1 } ?? (isLastSection ? lines.endIndex : 0))
        return result
    }

    /// The lines above the first section, which may be none, and then each section with its first line.
    private var sections: [Range<Int>] {
        let starts = [0] + lines.indices.filter { lines[$0].startsSection }
        let ends = starts.dropFirst() + [lines.endIndex]
        return zip(starts, ends).map { $0..<$1 }
    }

    /// A `--filter` above the first section doesn't count, as there'd be no lines for the project.
    private func isFiltered(_ section: Range<Int>) -> Bool {
        guard let first = lines[section].first, first.startsSection else { return false }
        return lines[section].contains(where: \.isFilter)
    }
}

private extension SwiftFormatConfig.Line {
    var startsSection: Bool {
        guard case .unknown(let raw) = self else { return false }
        let directive = ConfigLineSyntax.directive(in: raw)
        return directive.hasPrefix("[") && directive.contains("]")
    }

    /// Whether the line is a `--filter`. SwiftFormat takes `-filter` and `-f` for it too.
    var isFilter: Bool {
        guard case .unknown(let raw) = self else { return isOption("filter") }
        let name = ConfigLineSyntax.directive(in: raw).prefix { $0 != " " }.lowercased()
        return name.count > 1 && name.hasPrefix("-") && "-filter".hasPrefix(name)
    }
}

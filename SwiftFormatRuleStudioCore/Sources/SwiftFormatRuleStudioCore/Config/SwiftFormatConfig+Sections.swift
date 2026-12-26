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
/// Those lines and each such section are parts that SwiftFormat reads on their own, and then merges.
///
/// This is what SwiftFormat's README says, and what it does since 0.64.5. Before that, it applied a
/// section to every file, whatever its `--filter`, unless the file was given with `--config`.
extension SwiftFormatConfig {
    /// The lines that are for the whole project: all but those of sections with a `--filter`.
    var projectLines: [Line] {
        projectParts.flatMap(\.self)
    }

    /// The same lines, with those above the first section and those of each section apart.
    var projectParts: [[Line]] {
        // The Config tab asks for these for every rule and option it draws, and few files have sections.
        guard lines.contains(where: \.startsSection) else { return [lines] }
        return sections.filter { !$0.isEmpty && !isFiltered($0) }.map { Array(lines[$0]) }
    }

    /// The project's lines that count, as if they were all in one part.
    var mergedLines: [Line] {
        let parts = projectParts
        return parts.count > 1 ? Self.optionLines(merging: parts) + ruleLists.lines : parts.first ?? []
    }

    /// The same lines, without the rule lists if there are several parts, as those take longer to merge.
    var mergedOptionLines: [Line] {
        let parts = projectParts
        return parts.count > 1 ? Self.optionLines(merging: parts) : parts.first ?? []
    }

    /// The option lines that count. A later part's value replaces an earlier one's, a list's included.
    private static func optionLines(merging parts: [[Line]]) -> [Line] {
        var options: [Line] = []
        var laterKeys: Set<String> = ["lint-only"] // which is one of the rule lists
        for part in parts.reversed() {
            let partOptions = countingLines(in: part).filter { line in
                line.setting.map { !laterKeys.contains($0.key) } ?? false
            }
            options = partOptions + options
            laterKeys.formUnion(partOptions.compactMap { $0.setting?.key })
            laterKeys.subtract(["exclude", "unexclude"]) // which add up
        }
        return options
    }

    /// The project's rule lists, from all its parts.
    var ruleLists: ConfigRuleLists {
        var parts = projectParts.map(ConfigRuleLists.init)[...]
        var lists = parts.popFirst() ?? ConfigRuleLists([])
        for part in parts { lists.merge(part) }
        return lists
    }

    /// Where the lines start in which `--enable` or `--disable` counts for any rule.
    ///
    /// Before that, a later `--rules` would override it, or `all` in a later list of the other kind.
    /// `--enable all` does so in its own part too, so a `--disable` has to be in a later one, if any.
    func startOfCountingLines(ofKind kind: RuleDirectiveKind) -> Int {
        let parts = sections.filter { !isFiltered($0) }
        var start = 0
        for part in parts {
            let lists = ConfigRuleLists(Array(lines[part]))
            if kind == .disable, ConfigRuleLists.hasAll(lists.enabled), part != parts.last {
                start = part.upperBound
            } else if lists.rules?.isEmpty == false
                || ConfigRuleLists.hasAll(kind == .enable ? lists.disabled : lists.enabled) {
                start = part.lowerBound
            }
        }
        return start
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

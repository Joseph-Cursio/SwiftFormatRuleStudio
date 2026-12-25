//
//  SwiftFormatConfig+Editing.swift
//  SwiftFormatRuleStudio
//

extension SwiftFormatConfig {
    // MARK: - Options

    /// Sets an option value, updating the existing line in place (preserving its
    /// position) or appending a new one. Removes any duplicate lines for the key.
    ///
    /// The line keeps the comment and the quotes that the option's line has in `baseline`, or in
    /// this config if there is none. With the value it has there, it is that line again. A field
    /// sets its option at every keystroke, so this config may only have what was typed so far.
    ///
    /// For a list whose lines add up, the line keeps the comments of them all. Set back to the
    /// value they add up to, it is those lines again, if nothing else was edited.
    public mutating func setOption(key: String, value: String, baseline: Self? = nil) {
        let original = baseline ?? self
        var oldLines = original.lines.filter { $0.isOption(key) }
        if !RepeatedListOption.names.contains(key) { oldLines = Array(oldLines.prefix(1)) }

        if oldLines.count > 1, value == original.options[key],
           lines.filter({ !$0.isOption(key) }) == original.lines.filter({ !$0.isOption(key) }) {
            lines = original.lines
            return
        }

        let newLine: Line = if oldLines.count == 1, case .option(_, value, _) = oldLines[0] {
            oldLines[0]
        } else {
            .makeOption(key: key, value: value, replacing: oldLines.map(\.rendered))
        }

        var didSet = false
        var result: [Line] = []
        for line in lines {
            if line.isOption(key) {
                if !didSet {
                    result.append(newLine)
                    didSet = true
                }
                // drop duplicates
            } else {
                result.append(line)
            }
        }
        if !didSet {
            result = appendingDirective(newLine, to: result)
        }
        replaceLines(with: result)
    }

    /// Removes all lines setting the given option.
    public mutating func removeOption(key: String) {
        replaceLines(with: lines.filter { !$0.isOption(key) })
    }

    // MARK: - Rules

    /// Disables a rule: removes it from any `--enable`, adds it to `--disable`.
    public mutating func disableRule(_ name: String) {
        removeRule(name, from: .enable)
        addRule(name, to: .disable)
    }

    /// Enables an (opt-in) rule: removes it from any `--disable`, adds to `--enable`.
    public mutating func enableRule(_ name: String) {
        removeRule(name, from: .disable)
        addRule(name, to: .enable)
    }

    /// Removes any explicit enable/disable override for a rule (back to default).
    public mutating func clearRuleOverride(_ name: String) {
        removeRule(name, from: .enable)
        removeRule(name, from: .disable)
    }

    // MARK: - Rule directive helpers

    private mutating func addRule(_ name: String, to kind: RuleDirectiveKind) {
        // Already present in a directive of this kind? Nothing to do.
        if rulesAlreadyPresent(name, kind: kind) { return }

        if let index = firstIndex(ofKind: kind) {
            if case .ruleDirective(_, var rules, let raw) = lines[index] {
                rules.append(name)
                lines[index] = .makeRuleDirective(kind: kind, rules: rules, replacing: raw)
            }
        } else {
            replaceLines(with: appendingDirective(.makeRuleDirective(kind: kind, rules: [name]), to: lines))
        }
    }

    private mutating func removeRule(_ name: String, from kind: RuleDirectiveKind) {
        var result: [Line] = []
        for line in lines {
            // A line without the rule stays as it was written.
            if case .ruleDirective(let lineKind, var rules, let raw) = line, lineKind == kind, rules.contains(name) {
                rules.removeAll { $0 == name }
                let hasComment = ConfigLineSyntax.ending(of: raw).contains("#")
                if rules.isEmpty, !hasComment {
                    continue // drop an emptied directive line entirely
                }
                result.append(.makeRuleDirective(kind: kind, rules: rules, replacing: raw))
            } else {
                result.append(line)
            }
        }
        replaceLines(with: result)
    }

    func rulesAlreadyPresent(_ name: String, kind: RuleDirectiveKind) -> Bool {
        for case let .ruleDirective(lineKind, rules, _) in lines where lineKind == kind {
            if rules.contains(name) { return true }
        }
        return false
    }

    private func firstIndex(ofKind kind: RuleDirectiveKind) -> Int? {
        lines.firstIndex { line in
            if case .ruleDirective(kind, _, _) = line { return true }
            return false
        }
    }

    /// Replaces the lines after an edit, and ends a directive that would now go on with a blank line.
    ///
    /// One that ended the file may have another after it. In a file with Windows line endings, one
    /// may end the file now, which SwiftFormat refuses.
    private mutating func replaceLines(with newLines: [Line]) {
        let oldLast = lines.last
        lines = newLines
        if lineEnding == "\r\n" {
            guard let last = newLines.last, last != oldLast, ConfigLineSyntax.goesOn(last.rendered) else { return }
            lines.append(.blank(""))
        } else if let index = newLines.dropLast().firstIndex(where: { ConfigLineSyntax.goesOn($0.rendered) }),
                  !newLines[index + 1].isBlank {
            lines.insert(.blank(""), at: index + 1)
        }
    }

    /// Appends a directive after the last non-blank line, so it doesn't land
    /// below trailing blank lines (which keeps a tidy file).
    private func appendingDirective(_ directive: Line, to lines: [Line]) -> [Line] {
        var result = lines
        if let lastContent = result.lastIndex(where: { !$0.isBlank }) {
            result.insert(directive, at: lastContent + 1)
        } else {
            result.append(directive)
        }
        return result
    }
}

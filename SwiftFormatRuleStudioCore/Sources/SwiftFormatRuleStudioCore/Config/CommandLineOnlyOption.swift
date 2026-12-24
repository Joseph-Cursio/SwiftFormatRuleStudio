//
//  CommandLineOnlyOption.swift
//  SwiftFormatRuleStudio
//

/// The options SwiftFormat takes on its command line and refuses in a `.swiftformat` file.
///
/// The app hands a file's options to SwiftFormat as arguments, and SwiftFormat can't tell
/// that they came from a file. So these have to be left out, or opening somebody's project
/// could overwrite a file: `--output`, `--cache` and `--report` each name one to write.
nonisolated enum CommandLineOnlyOption {
    /// SwiftFormat 0.62.1's `commandLineArguments`, less those a file can hold. A test checks
    /// the list against the linked version's.
    static let names: Set<String> = [
        "base-config", "cache", "config", "dry-run", "filelist", "help", "infer-options",
        "lenient", "line-range", "lint", "options", "output", "output-tokens", "quiet",
        "report", "reporter", "rule-info", "script-input", "stdin-path", "strict",
        "unknown-rules", "verbose", "version",
    ]

    /// Whether SwiftFormat would read `argument` as one of these options.
    ///
    /// It follows SwiftFormat's `preprocessArguments`, which ignores case, takes `--dryrun` for
    /// `--dry-run`, and completes a flag with one hyphen: `-o` is `--output`. It does so for
    /// every argument, the value of another option included.
    static func matches(_ argument: String) -> Bool {
        if argument.hasPrefix("--") {
            let key = String(argument.unicodeScalars.dropFirst(2)).lowercased()
            return names.contains(key) || names.contains { $0.filter { $0 != "-" } == key }
        }
        if argument.hasPrefix("-") {
            // SwiftFormat takes the first match, and looks through these before the others.
            let flag = String(argument.unicodeScalars.dropFirst()).lowercased()
            return names.contains { $0.hasPrefix(flag) }
        }
        return false
    }
}

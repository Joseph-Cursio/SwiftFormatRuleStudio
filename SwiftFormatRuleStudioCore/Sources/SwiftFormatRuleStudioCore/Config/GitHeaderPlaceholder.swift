//
//  GitHeaderPlaceholder.swift
//  SwiftFormatRuleStudio
//

/// The placeholders in a `--header` that SwiftFormat fills in by running `git`.
///
/// `git` doesn't run in the App Sandbox: it stops with "cannot be used within an App Sandbox".
/// SwiftFormat then refuses to format at all when it needs an author, and takes a file's own
/// creation date for its first commit's.
///
/// Outside the sandbox, 0.62.1 puts a file's name in the shell command unescaped, so a name in
/// somebody else's project can run a command. SwiftFormat has fixed that since, after 0.64.8:
/// https://github.com/nicklockwood/SwiftFormat/pull/2975
///
/// So the app doesn't pass such a header on. (Should ``ConfigIsolation`` have no file to pass,
/// SwiftFormat reads the project's own, and its header with it.)
nonisolated enum GitHeaderPlaceholder {
    /// SwiftFormat 0.62.1's, from `FileHeaderMode.needsGitInfo`. A test checks them against the
    /// linked version's.
    static let all = ["{created}", "{created.year}", "{author}", "{author.name}", "{author.email}"]

    /// Options whose value can be a path, so that a folder named `{author}` is no header.
    private static let pathOptions: Set<String> = ["exclude", "unexclude", "filter"]

    /// Whether SwiftFormat could take the option's value as a header with one.
    ///
    /// That goes for nearly any option. After `--indent --header` it takes the value of an
    /// option it doesn't know as the header's.
    static func isIn(option key: String, value: String) -> Bool {
        !pathOptions.contains(key.lowercased()) && all.contains { value.contains($0) }
    }
}

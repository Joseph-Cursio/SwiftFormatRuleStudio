//
//  LintFolder.swift
//  SwiftFormatRuleStudio
//

import Foundation

/// Where SwiftFormat runs to lint a project's folder, and with which arguments, so that a relative
/// `--exclude` or `--unexclude` means what it does in the project's `.swiftformat`.
///
/// It runs in that folder, unless the folder's path has a character that means something in a
/// pattern. SwiftFormat 0.62.1 puts the folder before a relative pattern as it is. In one named
/// `[2025-12] App`, that makes an invalid pattern, and SwiftFormat crashes, which in-process is
/// the app. In `App [old]`, the pattern is valid, but doesn't match the folder.
///
/// For such a folder, the patterns are made absolute here. If one has a character that this can't be
/// sure of, such as a bracket, they all stay as they are, as SwiftFormat reads them together. It then
/// runs wherever the app does, where a relative pattern usually matches nothing.
nonisolated struct LintFolder {
    /// The folder to run in, or `nil` to run wherever the app does.
    let workingDirectory: String?
    let arguments: [String]

    private static let excludeOptions: Set<String> = ["--exclude", "--unexclude"]

    init(path: String, arguments: [String]) {
        // SwiftFormat lists files by their real path, which a pattern has to match.
        let folder = URL(fileURLWithPath: path, isDirectory: true).resolvingSymlinksInPath().path
        // SwiftFormat has `<<<` in a pattern for each `{…}`.
        if folder.contains("<<<") || folder.unicodeScalars.contains(where: "*?[{".unicodeScalars.contains) {
            workingDirectory = nil
            self.arguments = Self.absolutePatterns(in: arguments, from: Self.pattern(for: folder))
        } else {
            workingDirectory = folder
            self.arguments = arguments
        }
    }

    /// A pattern that matches the folder: its path, with a `*` for each part that isn't plain. As
    /// SwiftFormat only looks in that folder, it may match others too.
    ///
    /// Several in a part would take SwiftFormat very long: its regular expression tries every way to
    /// divide the name among them, for each file.
    private static func pattern(for folder: String) -> String {
        folder.split(separator: "/", omittingEmptySubsequences: false)
            .map { $0.unicodeScalars.allSatisfy(isPlain) ? String($0) : "*" }
            .joined(separator: "/")
    }

    /// The arguments with the relative patterns made absolute, if all are of plain characters and `*` or `?`.
    private static func absolutePatterns(in arguments: [String], from folder: String) -> [String] {
        var result = arguments
        for index in arguments.indices.dropFirst() where excludeOptions.contains(arguments[index - 1]) {
            let value = arguments[index]
            // Then what looks like the option may be another one's value.
            if value.hasPrefix("--") { return arguments }
            guard value.unicodeScalars.allSatisfy({ isPlain($0) || "/,*?".unicodeScalars.contains($0) }) else {
                return arguments
            }
            result[index] = value.split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .map { $0.hasPrefix("/") ? $0 : folder + "/" + $0 }
                .joined(separator: ",")
        }
        return result
    }

    private static func isPlain(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar {
        case "a"..."z", "A"..."Z", "0"..."9", " ", "-", "_", ".": true
        default: false
        }
    }
}

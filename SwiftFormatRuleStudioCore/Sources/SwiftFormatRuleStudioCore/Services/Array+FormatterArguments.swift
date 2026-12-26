//
//  Array+FormatterArguments.swift
//  SwiftFormatRuleStudio
//

nonisolated extension Array where Element == String {
    /// These arguments for `swiftformat` without the options named, such as `--exclude`, and
    /// their values.
    func removingOptions(_ names: Set<String>) -> [String] {
        var isRemoving = false
        return filter { argument in
            if argument.hasPrefix("--") { isRemoving = names.contains(argument.lowercased()) }
            return !isRemoving
        }
    }

    /// These arguments of a config for formatting one file's source, without the options that say
    /// which files to leave out. A config's arguments are all pairs of an option and its value.
    ///
    /// With `--stdin-path`, SwiftFormat returns an excluded file's source as it was. A relative
    /// pattern would also be taken from the app's working directory, not from the project.
    var forOneFile: [String] {
        stride(from: 0, to: count, by: 2)
            .filter { !["--exclude", "--unexclude"].contains(self[$0]) }
            .flatMap { self[$0..<Swift.min($0 + 2, count)] }
    }
}

//
//  ConfigMeaning.swift
//  SwiftFormatRuleStudioCoreTests
//

import Foundation
@testable import SwiftFormat
import SwiftFormatRuleStudioCore

/// What SwiftFormat makes of a configuration.
struct ConfigMeaning: Equatable {
    /// The options as the arguments that stand for them.
    let options: [String: String]
    /// The rules that `--lint` checks, and those that formatting applies.
    let lintRules: Set<String>
    let formatRules: Set<String>

    /// What it reads in a project's `.swiftformat`.
    ///
    /// SwiftFormat 0.62.1 adds the sections with a `--filter` too, which later versions don't.
    init(ofFile text: String) throws {
        let parts = try parseConfigFile(Data(text.utf8)).filter { $0["filter"] == nil }
        try self.init { try $0.addArguments(parts, in: "/project") }
    }

    /// What it reads in the arguments the app passes for the file.
    init(of config: SwiftFormatConfig) throws {
        let arguments = try preprocessArguments(config.commandLineArguments, optionsArguments)
        try self.init { try $0.addArguments(arguments, in: "/project") }
    }

    private init(_ read: (inout Options) throws -> Void) throws {
        var formatting = Options.default
        var linting = Options.default
        linting.lint = true
        try read(&formatting)
        try read(&linting)
        var arguments = argumentsFor(
            Options(fileOptions: formatting.fileOptions, formatOptions: formatting.formatOptions)
        )
        for key in ["exclude", "unexclude"] {
            // Naming a path twice means the same as once.
            arguments[key] = arguments[key].map { Set(parseCommaDelimitedList($0)).sorted().joined(separator: ",") }
        }
        options = arguments
        lintRules = linting.rules ?? []
        formatRules = formatting.rules ?? []
    }
}

import Gherkin
import SwiftFormatRuleStudioCore

/// The steps about reading a `.swiftformat` file.
extension StudioSteps {
    static func defineFileSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the .swiftformat file:") { world, context in
            try await world.writeFile(context.docString().content)
        }
        try registry.define("the .swiftformat file, with Windows line endings:") { world, context in
            try await world.writeFile(windowsLineEndings(context.docString().content))
        }
        try registry.define("no .swiftformat file") { world, _ in
            try await world.writeFile(nil)
        }
        try registry.define("a .swiftformat file that can't be read") { world, _ in
            try await world.writeFile(nil)
        }
        try registry.define("it is parsed") { world, _ in
            try await world.open()
        }
        try defineFileChecks(in: &registry)
    }

    private static func defineFileChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the option {string} is {string}") { world, context in
            let texts = texts(context)
            try await world.expectOption(texts[0], is: texts[1])
        }
        try registry.define("the option {string} isn't set") { world, context in
            try await world.expectOption(text(context), is: nil)
        }
        try registry.define("the enabled rules, in any order, are {string}") { world, context in
            let actual = try await world.opened().config.enabledRules
            try expectEqual(actual.sorted(), names(text(context)).sorted(), what: "The enabled rules")
        }
        try registry.define("the disabled rules, in any order, are {string}") { world, context in
            let actual = try await world.opened().config.disabledRules
            try expectEqual(actual.sorted(), names(text(context)).sorted(), what: "The disabled rules")
        }
        try registry.define("the allowlist is {string}") { world, context in
            guard let actual = try await world.opened().config.explicitRules else {
                throw StepFailure("There is no allowlist.")
            }
            try expectEqual(actual, names(text(context)), what: "The allowlist")
        }
        try registry.define("there is no allowlist") { world, _ in
            let actual = try await world.opened().config.explicitRules
            try expect(actual == nil, "The allowlist is \(actual ?? []).")
        }
        try registry.define("the ignored sections are {string}") { world, context in
            let actual = try await world.opened().ignoredSections
            try expectEqual(actual, names(text(context)), what: "The ignored sections")
        }
        try registry.define("serializing it gives back the same text") { world, _ in
            let model = try await world.opened()
            try await expectText(model.editedText, equals: world.textOnDisk(), what: "The serialized text")
        }
        try registry.define("the command-line arguments are:") { world, context in
            let actual = try await world.opened().commandLineArguments
            let expected = try context.dataTable().singleColumn()
            try expectEqual(rows: actual.map { [$0] }, expected.map { [$0] }, what: "The command-line arguments")
        }
    }

    /// `text` with a carriage return before every line break.
    static func windowsLineEndings(_ text: String) -> String {
        text.replacing("\n", with: "\r\n")
    }
}

extension StudioWorld {
    /// Checks the value of the option `key`, nil when it isn't set.
    func expectOption(_ key: String, is expected: String?) throws {
        let options = try opened().config.options
        guard let actual = options[key] else {
            let set = options.keys.sorted().joined(separator: ", ")
            try expect(expected == nil, "The option \"\(key)\" isn't set. Those set are: \(set).")
            return
        }
        guard let expected else {
            throw StepFailure("The option \"\(key)\" is set, to \"\(actual)\".")
        }
        try expectEqual(actual, expected, what: "The option \"\(key)\"")
    }
}

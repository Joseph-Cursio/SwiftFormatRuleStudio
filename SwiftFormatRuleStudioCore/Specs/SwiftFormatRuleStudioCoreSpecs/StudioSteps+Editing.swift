import Gherkin
import SwiftFormatRuleStudioCore

/// The steps about editing a `.swiftformat` file, each done as the app does it.
extension StudioSteps {
    static func defineEditingSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineEdits(in: &registry)
        try defineEditChecks(in: &registry)
    }

    private static func defineEdits(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the option {string} is set to {string}") { world, context in
            let texts = texts(context)
            try await world.open().setOption(key: texts[0], value: texts[1])
        }
        try registry.define("the option {string} is reset") { world, context in
            try await world.open().removeOption(key: text(context))
        }
        try registry.define("{string} is typed for the option {string}, whose default is {string}") { world, context in
            let texts = texts(context)
            let option = await FormatOption(name: "--" + texts[1], summary: "", defaultValue: texts[2])
            try await world.open().enterOption(option, text: texts[0])
        }
        try registry.define("the default rule {word} is turned {word}") { world, context in
            let texts = texts(context)
            try await world.open().setRuleEnabled(texts[0], enabled: isOn(texts[1]), isOnByDefault: true)
        }
        try registry.define("the opt-in rule {word} is turned {word}") { world, context in
            let texts = texts(context)
            try await world.open().setRuleEnabled(texts[0], enabled: isOn(texts[1]), isOnByDefault: false)
        }
        try registry.define("the deprecated rule {word} is turned {word}") { world, context in
            let texts = texts(context)
            let rule = await FormatRule(name: texts[0], ruleDescription: "", isDeprecated: true)
            try await world.open()
                .setRuleEnabled(rule.name, enabled: isOn(texts[1]), isOnByDefault: rule.isOnByDefault)
        }
        try registry.define("the preset {word} is applied") { world, context in
            try await world.applyPreset(text(context))
        }
        try registry.define("another program changes the file to:") { world, context in
            try await world.rewriteFile(context.docString().content)
        }
        try registry.define("the edits are reverted") { world, _ in
            try await world.opened().revert()
        }
    }

    private static func defineEditChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the edited file is:") { world, context in
            let actual = try await world.opened().editedText
            try expectText(actual, equals: context.docString().content, what: "The edited file")
        }
        try registry.define("the edited file, with Windows line endings, is:") { world, context in
            let actual = try await world.opened().editedText
            let expected = try windowsLineEndings(context.docString().content)
            try expectText(actual, equals: expected, what: "The edited file")
        }
        try registry.define("there are unsaved changes") { world, _ in
            let canSave = try await world.opened().canSave
            try expect(canSave, "There is nothing to save.")
        }
        try registry.define("there is nothing to save") { world, _ in
            let isDirty = try await world.opened().isDirty
            let text = try await world.opened().editedText
            try expect(!isDirty, "There are unsaved changes. The edited file is:\n\(text)")
        }
        try registry.define("the default rule {word} is shown {word}") { world, context in
            try await world.expectRule(texts(context), isOnByDefault: true)
        }
        try registry.define("the opt-in rule {word} is shown {word}") { world, context in
            try await world.expectRule(texts(context), isOnByDefault: false)
        }
        try registry.define("the deprecated rule {word} is shown {word}") { world, context in
            let texts = texts(context)
            let rule = await FormatRule(name: texts[0], ruleDescription: "", isDeprecated: true)
            try await world.expectRule(texts, isOnByDefault: rule.isOnByDefault)
        }
    }
}

extension StudioWorld {
    /// Applies the preset the menu lists as `name`.
    func applyPreset(_ name: String) throws {
        guard let preset = BuiltInPresets.all.first(where: { $0.name == name }) else {
            throw StepFailure("There is no preset \"\(name)\".")
        }
        try open().apply(preset)
    }

    /// Checks whether the app shows a rule on, given its name and `on` or `off`.
    func expectRule(_ nameAndState: [String], isOnByDefault: Bool) throws {
        let name = nameAndState[0]
        let isShownOn = try open().isRuleEnabled(name, isOnByDefault: isOnByDefault)
        try expect(
            isShownOn == StudioSteps.isOn(nameAndState[1]),
            "The rule \(name) is shown \(isShownOn ? "on" : "off")."
        )
    }
}

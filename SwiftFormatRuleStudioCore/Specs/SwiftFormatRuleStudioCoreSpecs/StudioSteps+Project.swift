import Gherkin
import SwiftFormatRuleStudioCore

/// The steps about a project in a real folder, which the app opens and SwiftFormat runs on.
extension StudioSteps {
    static func defineProjectSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("a project with the file {string}:") { world, context in
            try await world.writeProjectFile(context.docString().content + "\n", to: text(context))
        }
        try registry.define("the project is opened") { world, _ in
            try await world.open()
        }
        try registry.define("the file {string} is changed to:") { world, context in
            _ = try await world.projectOnDisk()
            try await world.writeProjectFile(context.docString().content + "\n", to: text(context))
        }
        try registry.define("the changes are saved") { world, _ in
            let config = try await world.opened()
            try await expect(config.canSave, "The Save button is off, as there is nothing to save.")
            await config.save()
        }
        try registry.define("\"swiftformat .\" is run in the project's folder") { world, _ in
            try await world.runSwiftFormat()
        }
        try registry.define("the file {string} holds:") { world, context in
            let path = try text(context)
            let actual = try await world.projectOnDisk().read(path)
            try expectText(actual, equals: context.docString().content + "\n", what: "The file \(path)")
        }
        try registry.define("the project's files are {string}") { world, context in
            let actual = try await world.projectOnDisk().files()
            try expectEqual(actual, names(text(context)), what: "The project's files")
        }
        try registry.define("it changes the files {string}") { world, context in
            try await expectEqual(world.reformattedFiles(), names(text(context)), what: "The files it changed")
        }
    }
}

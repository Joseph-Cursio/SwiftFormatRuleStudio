import Foundation
import Gherkin

/// The steps the features in Specs/Features use, exactly those Specs/STEPS.md lists. A new phrase goes in both. Each
/// area's steps are in an extension of their own.
enum StudioSteps {
    /// Every step of every area.
    static func registry() throws -> StepRegistry<StudioWorld> {
        var registry = StepRegistry<StudioWorld>()
        try defineFileSteps(in: &registry)
        try defineEditingSteps(in: &registry)
        try defineCatalogSteps(in: &registry)
        try defineAuditSteps(in: &registry)
        try defineProjectSteps(in: &registry)
        try defineSavingSteps(in: &registry)
        try definePreviewSteps(in: &registry)
        try defineFindingSteps(in: &registry)
        try defineTuneSteps(in: &registry)
        try defineExportSteps(in: &registry)
        return registry
    }

    /// Checks `context`'s table against `actual`, which holds a cell for each of the columns in `known`. The table can
    /// leave columns out, but not the first, which names the row, nor all the others, as it would check nothing.
    static func expectTable(_ context: StepContext, equals actual: [[String]], known: [String], what: String) throws {
        let table = try context.dataTable()
        let header = table.header ?? []
        let indices = try header.map { name in
            guard let index = known.firstIndex(of: name) else {
                throw StepFailure(
                    "The table has a column \"\(name)\". Its columns can be \(known.joined(separator: ", "))."
                )
            }
            return index
        }
        try expect(Set(indices).count == indices.count, "The table has a column twice.")
        try expect(indices.first == 0, "The table's first column is \"\(known.first ?? "")\".")
        try expect(indices.count > 1, "The table has no column that says anything about its rows.")
        let rows = actual.map { row in indices.map { row[$0] } }
        try expectEqual(rows: rows, Array(table.rows.dropFirst()), what: what, header: header)
    }

    /// Checks that `actual` is `expected`, showing each line of both, with its line endings, when it isn't.
    static func expectText(_ actual: String, equals expected: String, what: String) throws {
        func rows(_ text: String) -> [[String]] {
            text.replacing("\r\n", with: "\\r\n")
                .replacing("\r", with: "\\r")
                .components(separatedBy: "\n")
                .map { [$0] }
        }
        try expectEqual(rows: rows(actual), rows(expected), what: what)
    }

    /// The step's texts, one for each parameter of its phrase.
    static func texts(_ context: StepContext) -> [String] {
        context.arguments.map(\.text)
    }

    /// The step's one text.
    static func text(_ context: StepContext) throws -> String {
        guard let argument = context.arguments.first else {
            throw StepFailure("\"\(context.step.text)\" needs a text.")
        }
        return argument.text
    }

    /// The step's whole numbers.
    static func numbers(_ context: StepContext) throws -> [Int] {
        try context.arguments.map { argument in
            guard case .int(let number) = argument else {
                throw StepFailure("\"\(argument.text)\" isn't a whole number.")
            }
            return number
        }
    }

    /// The names in `list`, written `one, two`.
    static func names(_ list: String) -> [String] {
        list.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// Whether `word` is `on`, or else `off`. Any other word fails.
    static func isOn(_ word: String) throws -> Bool {
        switch word {
        case "on": return true
        case "off": return false
        default: throw StepFailure("A rule is \"on\" or \"off\", not \"\(word)\".")
        }
    }
}

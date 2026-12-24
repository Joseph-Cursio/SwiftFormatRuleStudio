# Specs: living documentation

What `SwiftFormatRuleStudioCore` does, written as Gherkin scenarios that run as tests, so the documentation can't quietly become wrong. Each scenario gives a `.swiftformat` file, an edit or some of SwiftFormat's output, and says exactly what the app makes of it.

**Status: executed by `swift test`.** Every scenario is a test case of the `SwiftFormatRuleStudioCoreSpecs` target. A file that doesn't parse fails the run, naming its file and line, rather than being left out. A scenario tagged `@wip` is a known bug, and one tagged `@undecided` an open question; each links its GitHub issue.

## Running them

```bash
cd SwiftFormatRuleStudioCore && swift test --filter '^SwiftFormatRuleStudioCoreSpecs\.'
```

That runs the scenarios, and the tests of their steps. The app's Xcode scheme doesn't, as it tests only the app.

Each scenario's test case is named by its file, line and name, such as `editing.feature:10 The first line changes in place, and later ones for the same option go`; an outline's line is its example row's. A failure says which step failed and why, with the feature's rows beside the actual ones, and points at the step's line in the `.feature` file, so Xcode opens the feature there. A step no definition matches fails too, with the definition to write; in a `@wip` scenario that reads as the known bug, so a test of its own checks that every step has one.

## Layout

| Path | Holds |
|---|---|
| [Features/config/swiftformat_file.feature](Features/config/swiftformat_file.feature) | How a `.swiftformat` file is read, what is kept of it, and the arguments it becomes |
| [Features/config/editing.feature](Features/config/editing.feature) | How an edit changes the file, when it leaves no trace, and which rules are shown on |
| [Features/catalog/swiftformat_output.feature](Features/catalog/swiftformat_output.feature) | What is read from `swiftformat --rules`, `--ruleinfo` and `--options` |
| [Features/catalog/categories.feature](Features/catalog/categories.feature) | Which category a rule is in, and why |
| [Features/audit/impact_report.feature](Features/audit/impact_report.feature) | How SwiftFormat's findings become the audit's counts and rankings |
| [STEPS.md](STEPS.md) | The step vocabulary: every phrase a feature may use, and what it does |
| [SwiftFormatRuleStudioCoreSpecs](SwiftFormatRuleStudioCoreSpecs) | The test target: the step definitions, their own tests, and the tests that run every feature |

Writing the file when it is saved, the live preview, the Tune tab's scans, the presets' contents and the CSV and HTML exports have no feature yet.

The parser and runner are [SwiftGherkin](https://github.com/Joseph-Cursio/SwiftGherkin)'s, not Cucumber's: a package with no dependencies of its own, which only the spec target uses. It reads English keywords only, and its step phrases are a subset of Cucumber Expressions ([STEPS.md](STEPS.md) says which). It is stricter than Cucumber wherever a slip would let a scenario pass having checked nothing.

## Reading a feature

- A `Rule:` groups the scenarios that show one rule.
- A comment above a scenario says what isn't plain from it.
- `@wip` marks a scenario that says what should happen, and isn't expected to pass yet. Its failure is recorded as a known issue, and once it passes the test fails at the scenario's line, saying to take the tag off.
- `@undecided` marks a scenario that says what happens today, which may not be what should happen; its comment says what the question is. It runs like any other.
- Both need a link to their GitHub issue in the comment, or a test fails. To list them, from the repository's root: `grep -rn -A1 -E '@(wip|undecided)' SwiftFormatRuleStudioCore/Specs/Features`.

What SwiftFormat itself does, where a comment says so, was checked with SwiftFormat 0.62.1. No scenario runs it, so check those again when the linked version changes.

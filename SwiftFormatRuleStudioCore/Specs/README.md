# Specs: living documentation

What `SwiftFormatRuleStudioCore` does, written as Gherkin scenarios that run as tests, so the documentation can't quietly become wrong. Each scenario gives a `.swiftformat` file, an edit, some of SwiftFormat's output or a small project on the disk, and says exactly what the app makes of it.

To see the features by what they let a user do, with what is missing and what to work on next, read [OUTCOMES.md](OUTCOMES.md).

**Status: executed by `swift test`.** Every scenario is a test case of the `SwiftFormatRuleStudioCoreSpecs` target. A file that doesn't parse fails the run, naming its file and line, rather than being left out. A scenario tagged `@wip` is a known bug, and one tagged `@undecided` an open question; each links its GitHub issue.

## Running them

```bash
cd SwiftFormatRuleStudioCore && swift test --filter '^SwiftFormatRuleStudioCoreSpecs\.'
```

That runs the scenarios, the tests of their steps, and a test that [OUTCOMES.md](OUTCOMES.md) links to every feature file, so list a new one there. The app's Xcode scheme doesn't, as it tests only the app.

Each scenario's test case is named by its file, line and name, such as `editing.feature:10 The first line changes in place, and later ones for the same option go`; an outline's line is its example row's. A failure says which step failed and why, with the feature's rows beside the actual ones, and points at the step's line in the `.feature` file, so Xcode opens the feature there. A step no definition matches fails too, with the definition to write; in a `@wip` scenario that reads as the known bug, so a test of its own checks that every step has one.

## Layout

| Path | Holds |
|---|---|
| [Features/config/swiftformat_file.feature](Features/config/swiftformat_file.feature) | How a `.swiftformat` file is read, what is kept of it, and the arguments it becomes |
| [Features/config/editing.feature](Features/config/editing.feature) | How an edit changes the file, when it leaves no trace, and which rules are shown on |
| [Features/config/presets.feature](Features/config/presets.feature) | What each preset writes, and what SwiftFormat makes of it |
| [Features/config/saving.feature](Features/config/saving.feature) | What a save writes, the backup it makes, and what is left when it fails |
| [Features/catalog/swiftformat_output.feature](Features/catalog/swiftformat_output.feature) | What is read from `swiftformat --rules`, `--ruleinfo` and `--options` |
| [Features/catalog/categories.feature](Features/catalog/categories.feature) | Which category a rule is in, and why |
| [Features/catalog/finding_rules.feature](Features/catalog/finding_rules.feature) | Which rules a search or a filter finds, and what a rule's page and example show |
| [Features/preview/live_preview.feature](Features/preview/live_preview.feature) | What the Preview tab shows for pasted code and for a project's file |
| [Features/audit/impact_report.feature](Features/audit/impact_report.feature) | How SwiftFormat's findings become the audit's counts and rankings |
| [Features/audit/same_as_the_command.feature](Features/audit/same_as_the_command.feature) | Whether an audit lists the files that `swiftformat .` changes, and where the two differ |
| [Features/audit/export.feature](Features/audit/export.feature) | What the exported CSV and HTML files hold |
| [Features/tune/free_wins.feature](Features/tune/free_wins.feature) | Which rules the Tune tab calls free wins, and what enabling them does |
| [Features/tune/option_values.feature](Features/tune/option_values.feature) | Which option values the Tune tab suggests, and what adopting one does |
| [Features/tune/new_rules.feature](Features/tune/new_rules.feature) | Which rules it tries for "New since" a version |
| [OUTCOMES.md](OUTCOMES.md) | What users can do with the app, the features that serve each outcome, and what is missing |
| [STEPS.md](STEPS.md) | The step vocabulary: every phrase a feature may use, and what it does |
| [SwiftFormatRuleStudioCoreSpecs](SwiftFormatRuleStudioCoreSpecs) | The test target: the step definitions, their own tests, and the tests that run every feature |

The scenarios run Core. What only the app's views do, such as choosing where to save an exported file, isn't in any of them. Where a step has to repeat what a view does, as in the Tune tab, [STEPS.md](STEPS.md) says so, and the step has to change with the view.

The parser and runner are [SwiftGherkin](https://github.com/Joseph-Cursio/SwiftGherkin)'s, not Cucumber's: a package with no dependencies of its own, which only the spec target uses. It reads English keywords only, and its step phrases are a subset of Cucumber Expressions ([STEPS.md](STEPS.md) says which). It is stricter than Cucumber wherever a slip would let a scenario pass having checked nothing.

## Reading a feature

- A `Rule:` groups the scenarios that show one rule.
- A comment above a scenario says what isn't plain from it.
- `@wip` marks a scenario that says what should happen, and isn't expected to pass yet. Its failure is recorded as a known issue, and once it passes the test fails at the scenario's line, saying to take the tag off.
- `@undecided` marks a scenario that says what happens today, which may not be what should happen; its comment says what the question is. It runs like any other.
- Both need a link to their GitHub issue in the comment, or a test fails. To list them, from the repository's root: `grep -rn -A1 -E '@(wip|undecided)' SwiftFormatRuleStudioCore/Specs/Features`.

The scenarios about the preview, the presets, the audit of a project on the disk, the Tune tab, and the rules' pages and examples run the SwiftFormat that is linked into the app, 0.62.1. Some of them state its lists and counts, so a few will fail when that version changes, and need a look then. Where only a comment says what SwiftFormat does, no scenario checks it: look at those again too.

A scenario with a project on the disk makes it in a temporary folder of its own, and takes it away afterwards.

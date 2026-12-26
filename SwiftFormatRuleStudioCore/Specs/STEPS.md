# Step vocabulary

The phrases the feature files in `Features/` may use, what each one means to a reader, and what its step definition does. Keep the list small: a new phrase belongs here only when no existing one can say it. Steps describe what a user sees (a file, a rule's state, a report), never how the package is built.

The step definitions are in `SwiftFormatRuleStudioCoreSpecs/StudioSteps.swift` and its extensions, one per area, and are exactly the phrases below: a test compares the two, and another fails for a phrase no feature uses. The state a scenario builds up is in `StudioWorld.swift`. `StudioStepsTests.swift` and its extensions run each Then against a scenario that says something false, so a check that stopped checking would fail there. The steps use only the package's public API, and its test support. None reads the disk or runs SwiftFormat. Each scenario gets a world of its own, on the main actor, because most of the package is.

A phrase is literal text with four parameters: `{int}`, `{float}`, `{word}` (anything up to whitespace) and `{string}` (in double or single quotes, which the value leaves out). That is [SwiftGherkin](https://github.com/Joseph-Cursio/SwiftGherkin)'s subset of Cucumber Expressions: `(s)` and `/` are literal, not optional text or alternatives, and `\{` stands for a brace. A phrase matches a step's whole text, whatever its keyword. A step two phrases match fails as ambiguous.

A list of names in quotes is written `"one, two"`, and `""` is none.

## Given

| Phrase | Means | Step definition |
|---|---|---|
| `Given the .swiftformat file:` and a doc string | The project's file holds this text, with no line break after its last line. A scenario has one file. | What a `SourceFileReading` in memory gives for it. |
| `Given the .swiftformat file, with Windows line endings:` and a doc string | The same, with a carriage return before every line break. | The same. |
| `Given no .swiftformat file` | The project has none. | Reading it throws. |
| `Given a .swiftformat file that can't be read` | There is one, but reading it fails. `ConfigModel` can't tell this from the last. | Reading it throws. |
| `Given swiftformat --rules prints:` and a doc string | What the command writes on its standard output. | `RuleListParser.parse(_:)`. |
| `Given swiftformat --ruleinfo {word} prints:` and a doc string | The same, for one rule. | `RuleInfoParser.parse(_:)`. |
| `Given swiftformat --ruleinfo, for the rules {string}, prints:` and a doc string | What it prints without a rule's name, which is every rule. The list is of the rules the app knows from `--rules`. | `RuleInfoParser.descriptions(from:knownRuleNames:)`. |
| `Given swiftformat --options prints:` and a doc string | The same, for every option. | `OptionsParser.parse(_:)`. |
| `Given SwiftFormat reports:` and a doc string | What `swiftformat --lint` finds in the project, in the JSON that its `--reporter json` writes. | The `reporterOutput` of a stand-in for SwiftFormat. |
| `Given SwiftFormat sums up {string}` | The line it prints at the end, which has the number of files it checked. | The stand-in's `summary`. |
| `Given SwiftFormat fails, saying {string}` | It stops with this error, and reports nothing. | The stand-in throws `SwiftFormatError.executionFailed`. |

## When

An edit opens the file first, if it isn't open.

| Phrase | Means | Step definition |
|---|---|---|
| `When it is parsed` | The app opens the file. | `ConfigModel.load(from:)`. |
| `When the option {string} is set to {string}` | The option gets this value, as when it is chosen from the option's menu or adopted in the Tune tab. The name has no `--`. | `ConfigModel.setOption(key:value:)`. |
| `When the option {string} is reset` | Its reset button, or its menu's "(omitted)". | `ConfigModel.removeOption(key:)`. |
| `When {string} is typed for the option {string}, whose default is {string}` | Text is typed into the option's field. | `ConfigModel.enterOption(_:text:)`. |
| `When the default rule {word} is turned {word}` | The switch of a rule that is on unless it is disabled, `on` or `off`. | `ConfigModel.setRuleEnabled(_:enabled:isOnByDefault:)`. |
| `When the opt-in rule {word} is turned {word}` | The switch of a rule that is off unless it is enabled. | The same. |
| `When the deprecated rule {word} is turned {word}` | The switch of a rule SwiftFormat marks as deprecated. | The same, with the default of the `FormatRule`. |
| `When the preset {word} is applied` | A preset is chosen from the Presets menu, by its name. | `ConfigModel.apply(_:)`. |
| `When another program changes the file to:` and a doc string | The file on disk changes while it is open. | What reading it gives from now on. |
| `When the edits are reverted` | The Revert button. | `ConfigModel.revert()`. |
| `When the project is audited` | The audit runs, with the options of the `.swiftformat` file if one is open. | `ImpactModel.runScan(path:)`, with the stand-in. |

## Then

A table lists everything, in order, except that of the categories, which lists the rules it asks about. Its first column names the row, and it can leave out any other column but not all of them. A column the step doesn't know fails.

| Phrase | Means | Step definition |
|---|---|---|
| `Then the option {string} is {string}` | The option's value in the file, `""` when it has none. | `SwiftFormatConfig.options`. |
| `Then the option {string} isn't set` | The file doesn't set it. | The same. |
| `Then the enabled rules, in any order, are {string}` | The rules the file enables. | `SwiftFormatConfig.enabledRules`. |
| `Then the disabled rules, in any order, are {string}` | The rules it disables. | `SwiftFormatConfig.disabledRules`. |
| `Then the allowlist is {string}` | The rules after `--rules`, in the order written. | `SwiftFormatConfig.explicitRules`. |
| `Then there is no allowlist` | It has no `--rules`. | The same, nil. |
| `Then the ignored sections are {string}` | The first lines of the sections the app leaves out, in order. | `ConfigModel.ignoredSections`. |
| `Then serializing it gives back the same text` | Saving would write exactly what the file holds. | `ConfigModel.editedText`. |
| `Then the command-line arguments are:` and a one-column table without a header | What the app passes to SwiftFormat for the file, an argument to a row. | `ConfigModel.commandLineArguments`. |
| `Then the edited file is:` and a doc string | What saving would write, to the last line break. | `ConfigModel.editedText`. |
| `Then the edited file, with Windows line endings, is:` and a doc string | The same, with a carriage return before every line break. | The same. |
| `Then there are unsaved changes` | The Save button is enabled. | `ConfigModel.canSave`. |
| `Then there is nothing to save` | The edited text is the opened or saved one. | `ConfigModel.isDirty`. |
| `Then the default rule {word} is shown {word}` | The app shows a rule that is on unless disabled as `on` or `off`. This opens the file too. | `ConfigModel.isRuleEnabled(_:isOnByDefault:)`. |
| `Then the opt-in rule {word} is shown {word}` | The same, for a rule that is off unless enabled. | The same. |
| `Then the deprecated rule {word} is shown {word}` | The same, for a rule SwiftFormat marks as deprecated. | The same, with the default of the `FormatRule`. |
| `Then the rules are:` and a table of `rule`, `by default`, `marked` | The rules read. **by default** is `on` or `off`, and **marked** is `opt-in`, `deprecated` or empty. | The `FormatRule` made from each entry. |
| `Then the rule is {word}, described as {string}` | The rule's name and description. | `ParsedRuleInfo`. |
| `Then its options are {string}` | The options that tune it, in the order printed. | `ParsedRuleInfo.relatedOptions`. |
| `Then its example is:` and a doc string | Its example. | `ParsedRuleInfo.example`. |
| `Then it has no example` | It has none. | The same, nil. |
| `Then the descriptions are:` and a table of `rule`, `description` | The description of each rule that has one, by rule name. | What `RuleInfoParser.descriptions(from:knownRuleNames:)` gave. |
| `Then the options are:` and a table of `option`, `kind`, `values`, `default`, `summary` | The options read. **kind** decides the control the app shows. **default** is `(none)` when the app knows none. | `FormatOption`. |
| `Then the rules are in the categories:` and a table of `rule`, `category`, `decided by` | Each rule's category. **decided by** is `table`, the app's own, or `name`, words in the rule's name. | `FormatRuleClassifier`. |
| `Then SwiftFormat was run with:` and a one-column table without a header | What the audit passed to SwiftFormat besides the project's path, an argument to a row. | The arguments the stand-in was given. |
| `Then {int} of {int} checked files would change` | How many files have findings, and how many were checked. | `ImpactReport.filesAffected` and `filesChecked`. |
| `Then there are {int} findings` | The findings of all rules. | `ImpactReport.totalFindings`. |
| `Then the rules rank:` and a table of `rule`, `files`, `findings` | Every rule with findings, in the report's order. | `ImpactReport.ruleImpacts`. |
| `Then {word} would change the files:` and a table of `file`, `findings`, `lines` | The files a rule has findings in, in the report's order. | `RuleImpact.files`. |
| `Then the project is shown as already formatted` | The report says so. | `ImpactReport.isClean`. |
| `Then the audit fails` | It shows an error instead of a report. | `ImpactModel.state`. |
| `Then the audit fails, saying {string}` | The same, with the whole message. | The same. |

## Tags

| Tag | Means |
|---|---|
| `@undecided` | The scenario states what happens today, which may not be what should happen. Its comment says what the question is, and links the issue that tracks it. It runs like any other scenario, and its test case's name ends in `[@undecided]`. |
| `@wip` | The scenario states what should happen, and isn't expected to pass yet. The comment above it links the issue. Its failure is recorded as a known issue, and once it passes the test fails at the scenario's line, saying to take the tag off. |

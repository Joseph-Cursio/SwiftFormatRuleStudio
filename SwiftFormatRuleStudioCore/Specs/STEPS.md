# Step vocabulary

The phrases the feature files in `Features/` may use, what each one means to a reader, and what its step definition does. Keep the list small: a new phrase belongs here only when no existing one can say it. Steps describe what a user sees (a file, a rule's state, a report), never how the package is built.

The step definitions are in `SwiftFormatRuleStudioCoreSpecs/StudioSteps.swift` and its extensions, one per area, and are exactly the phrases below: a test compares the two, and another fails for a phrase no feature uses. The state a scenario builds up is in `StudioWorld.swift`. `StudioStepsTests.swift` and its extensions run each Then against a scenario that says something false, so a check that stopped checking would fail there. The steps use only the package's public API, and its test support. Scenarios about the text of the file, or about what SwiftFormat prints, read no disk and run nothing. Those about pasted code and the rules' examples run the SwiftFormat built into the app, without a project. The others have a project in a real folder of their own, where the app's code reads and writes real files and that SwiftFormat runs too. Each scenario gets a world of its own, on the main actor, because most of the package is.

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
| `Given a project with the file {string}:` and a doc string | The project has this file, in a new folder on the disk. Repeat it for each file. `.swiftformat` is one of them, and `../` puts a file above the project's folder. A line break follows the last line. | `ProjectOnDisk`. |
| `Given a project with the file {string}, with Windows line endings:` and a doc string | The same, with a carriage return before every line break, the last one too. | The same. |
| `Given the file {string} is a symbolic link to {string}` | The project has a link here, which leads to the second path, from the project's folder. | Makes the link. The file it leads to has to be there. |
| `Given the file {string} is locked` | The file can't be changed or deleted, as when Locked is ticked in Finder's Get Info window. | Sets the file's immutable flag. |
| `Given the project's folder can't be written to` | The user may read the folder, but may not add, change or delete files in it. | Takes the right to write from the folder. |
| `Given a SwiftFormat with the rules:` and a table of `rule`, `category`, `marked`, `description` | The Rules tab shows these made-up rules. **marked** is `opt-in`, `deprecated` or empty, and it and **description** can be left out. | `RuleStudioModel.load()`, with a made-up `CatalogLoading`. |
| `Given the SwiftFormat that is built into the app` | The Rules tab shows the rules of the real one. The copy that the app keeps on the disk isn't read or written. | `RuleStudioModel.load()`, with a `CatalogLoader` that has no cache. |
| `Given the project's folder is named {string}` | The folder's name, which an exported page gives. Only for a project that isn't in a real folder. Without it, the name is `project`, or `Project` for a real folder. | The `workspaceName` of `ImpactReportExporter`. |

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
| `When the project is audited` | The audit runs, with the options of the `.swiftformat` file. A project in a real folder is opened first if it isn't open. Otherwise the options count only if the file is open. | `ImpactModel.runScan(path:)`, with the stand-in, or with SwiftFormat itself if the project is in a real folder. That one doesn't use the cache in the user's Library, as the app's does. |
| `When the project is opened` | The project's folder is chosen, and the app reads its `.swiftformat`. Later steps do it too, if it isn't open. | `ConfigModel.load(from:)`. |
| `When the file {string} is changed to:` and a doc string | Another program changes a file in the project's folder. | Writes the file. |
| `When the changes are saved` | The Save button. It fails if there is nothing to save, as the button is off then. | `ConfigModel.save()`. |
| `When the option {string} is set to {string} and saved, then to {string} and saved, in the same second` | Two edits, with the Save button after each, in one second of the clock. If a new second starts in between, both are undone and done again, up to 10 times. | `ConfigModel.setOption(key:value:)` and `save()`, twice. |
| `When the project's folder can be written to again` | The user gets back the right to write in the folder. | Gives it back. |
| `When "swiftformat ." is run in the project's folder` | Someone runs the command there in Terminal, with the version that is built into the app. It fails if SwiftFormat reports an error, and then changes nothing, though the command would still have changed the other files. | `ProjectOnDisk.runSwiftFormat()`, which calls what the command calls. |
| `When this code is pasted into the Preview tab:` and a doc string | Code that belongs to no file is shown there, with a line break after its last line. From now on the preview follows the settings as they are in the app. | `LivePreviewModel.formatNow()`, with the `source` and `extraArguments` that the tab sets, and SwiftFormat itself. |
| `When this code, without a last line break, is pasted into the Preview tab:` and a doc string | The same, but the code ends with its last line. | The same. |
| `When this code, with Windows line endings, is pasted into the Preview tab:` and a doc string | The same, with a carriage return before every line break, the last one too. | The same. |
| `When this code is pasted before SwiftFormat has finished with the last:` and a doc string | SwiftFormat is still looking for the rules that change the code before, and finishes after the new code has its result. | Two calls of `LivePreviewModel.formatNow()`. The first waits for the second, so no timing is involved. |
| `When the file {string} is opened in the Preview tab` | A file in the project's folder is chosen from the tab's list. | The same as for pasted code, with the file's text and its path as the `stdinPath`. |
| `When {string} is typed in the search field` | The search field of the Rules tab holds this text, spaces and all. | `RuleStudioModel.filter`. |
| `When the availability filter is set to {string}` | `All`, `Default` or `Opt-in` is chosen above the list of rules. | The same. |
| `When the category filter is set to {string}` | A category, or `All categories`, is chosen there. | The same. |
| `When the rule {word} is selected` | A rule is chosen in the list, and its page is shown. | `RuleStudioModel.select(_:)`. |
| `When Tune's menu is set to {string}` | A choice in the Tune tab's Scan menu, "All disabled rules" until then, or "New since" and an older version. | `TuneScanScope`, and `TuneModel.reset()` if the choice changes, as `TuneView` does. |
| `When Tune scans the project` | The Tune tab's Scan button. With "Given swiftformat --rules prints", the app knows only the rules in that text; SwiftFormat itself still does the scan. It ends when the option values have been tried too. | `TuneModel.runScan(path:candidateRuleNames:)`, then `findOptionOpportunities(allOptions:currentValues:)`. The step copies `TuneView.scan()`, which is in the App target. Its SwiftFormat doesn't use the cache in the user's Library, as the app's does. |
| `When Tune starts a scan that is held up` | The same, but the scan stops before it tries its first rule, as one of a large project would still be running. | The same, with a stand-in that passes everything on to SwiftFormat, but waits first until the next step. |
| `When the scan that was held up ends` | It goes on, and ends. | Lets the stand-in go on, and waits for the scan. |
| `When the project in the folder {string} is opened instead` | The user chooses another folder, which is written as it is seen from the first project's. Later Tune scans and saves are of that one, but the audit and `swiftformat .` still use the first. | `ConfigModel.load(from:)` and `TuneModel.reset()`. The step copies `RootView.openProject(at:)`, which is in the App target, but for its audit. |
| `When every free win is enabled` | The Enable All button, which saves the file too. | The step copies `TuneResultsView.enableAll(_:)`, in the App target, call by call. That first sets `--swift-version` to the scan's version if the file has none (`persistScanSwiftVersion()`), then calls `ConfigModel.setRuleEnabled(_:enabled:isOnByDefault:)` for each rule, and then `save()`. |
| `When the free win {word} is enabled` | The Enable button beside a free win. It fails if the rule isn't listed as one. | The same for one rule, a copy of `TuneResultsView.enable(_:)`. |
| `When the suggestion for {word} is adopted` | The Adopt button beside a suggested option value. | A copy of `TuneResultsView.adoptRule(_:improving:)`: it sets the version in the same way, sets each option, or removes it if the value is its default, enables the rule and saves. |
| `When the report is exported as {word}, dated {string}` | `CSV` or `HTML` is chosen from the Export menu, and the text is the date and time then. As in the app, it can't be done when the audit found nothing. | `ImpactReportExporter.export(_:as:workspaceName:timestamp:)`. |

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
| `Then the file {string} holds:` and a doc string | What a file in the project's folder holds now, to its last line break. | Reads the file. |
| `Then the project's files are {string}` | Every file in the project's folder, hidden ones too, in order. | Lists the folder. |
| `Then the project's files, with * for what differs each time, are {string}` | The same, with `*` for the time in the name of a backup, and for the identifier in that of a temporary file, which no save should leave. | The same, with those names changed. |
| `Then a backup of the file holds:` and a doc string | One of the backups beside the `.swiftformat` file holds this, to its last line break. The name of a backup is `.swiftformat.<seconds>.backup`. | Reads each file whose name starts and ends like that. |
| `Then the file {string}, with Windows line endings, holds:` and a doc string | The same as `the file {string} holds:`, with a carriage return before every line break, the last one too. | Reads the file. |
| `Then the file {string} has the lines:` and a doc string | All the lines of a file in the project's folder, whether or not a line break follows the last. | Reads the file. |
| `Then the last line of the file {string} has no line break after it` | The file ends with the last character of its last line. | The same. |
| `Then the save fails, with a message that names the file {string}` | The app shows an error, and the one `.swiftformat` file it names is this, with `*` as above. The system words the rest of the message, in the user's language. | `ConfigModel.lastError`. |
| `Then no error is shown` | The app shows none. | The same, nil. |
| `Then it changes the files {string}` | The files that `swiftformat .` changed, in order. | Compares every file before and after. |
| `Then the formatted output is:` and a doc string | All of the formatted code, which ends with a line break. | `LivePreviewModel.formattedSource`. |
| `Then the preview's diff is:` and a doc string | The whole diff. A line is after a sign and a space: `-` for one that goes, `+` for one that comes, and a space for one that stays. An empty line is only its sign. | `LivePreviewModel.diff`, without the empty line that a last line break makes, if it stays. |
| `Then the preview says that the code is already formatted` | It has a result, and nothing changes. | `LivePreviewModel.state` and `hasChanges`. |
| `Then the rules triggered are:` and a table of `line`, `rule` | The list below the code, in order: each change by its line in the code as it was, and the rule that made it. | `LivePreviewModel.changes`. |
| `Then no rules are triggered` | That list is empty. | The same. |
| `Then the preview shows an error that mentions {string}` | It shows an error instead of a diff, and the message has this text in it. | `LivePreviewModel.state`. |
| `Then the preview has no diff and no formatted output` | Both are empty. | `LivePreviewModel.diff` and `formattedSource`. |
| `Then the Rules tab lists:` and a table of `category`, `rules` | Every section of the list, in order, with its rules in order. | `RuleStudioModel.groupedRules`. |
| `Then the Rules tab says that no rule matches` | The list is empty, and the tab says so. | `RuleStudioModel.hasNoMatches`. |
| `Then the Rules tab lists {int} rules, each with a description` | The number of rules in all sections, none of which has an empty description. | `RuleStudioModel.groupedRules`. |
| `Then the rule's details are:` and a table of `detail`, `shown` | What the selected rule's page says about it. **marked** is `opt-in` or empty, and **options** are the ones that the page has a control for. | `RuleStudioModel.selectedRuleDetail` and `options`. The step repeats `RuleDetailView.matchedOptions(for:)`, which is in the App target. |
| `Then the rule's example changes like this:` and a doc string | The diff of the example on the selected rule's page, made with that rule alone and its options in the settings. It is written as the preview's diff is. | `LivePreviewModel`, with `FormatRule.liveExampleSource`. The step repeats `RuleLiveExampleView`, which is in the App target, with its Swift version, 6.0. |
| `Then the example of every listed rule changes, but for:` and a table of `rule`, `shown` | The rules whose example stays as it is, in the list's order. **shown** is what the page has to say about it: a `note` in place of the example, a `hint` above it that names an option, `nothing`, or an error. | The same, and `CuratedLiveExample`. |
| `Then Tune counts {int} free wins, {int} to review and {int} rules scanned` | The three numbers above the results. A rule that has been enabled since the scan counts only in the last. | `TuneModel.freeWins`, `churn` and `results`, without the rules that are on, as `TuneResultsView` leaves them out. |
| `Then the rules tried are {string}` | Every rule that the scan tried, in order. | `TuneModel.results`. |
| `Then the free wins are {string}` | The rules listed under "Free wins", in order. There are none if the scan failed, and the step fails if there was no scan. | `TuneModel.freeWins`, without the rules that are on. |
| `Then the rules to review are:` and a table of `rule`, `files`, `findings` | The rules listed under "Needs review", in order. | `TuneModel.churn`, without the rules that are on. |
| `Then Tune suggests:` and a table of `rule`, `options`, `changes left` | Every suggested option value, in the order of the rules to review. With 0 changes left, the tab calls it a "free win available". | `TuneModel.optionOpportunities`. |
| `Then Tune shows no results` | The tab offers a scan, as it does before the first one. | `TuneModel.state` is `idle`. |
| `Then the exported file holds:` and a doc string | The whole text of the last exported file. It has no line break after its last line. | What the exporter gave. |
| `Then the exported page reads:` and a doc string | Everything a reader sees on the last exported HTML page: a line for each heading and paragraph, and one for each row of a table, with ` \| ` between its cells. | The text of the page's `body`, read as HTML. |

## Tags

| Tag | Means |
|---|---|
| `@undecided` | The scenario states what happens today, which may not be what should happen. Its comment says what the question is, and links the issue that tracks it. It runs like any other scenario, and its test case's name ends in `[@undecided]`. |
| `@wip` | The scenario states what should happen, and isn't expected to pass yet. The comment above it links the issue. Its failure is recorded as a known issue, and once it passes the test fails at the scenario's line, saying to take the tag off. |

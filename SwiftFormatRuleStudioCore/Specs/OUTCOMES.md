# Desired outcomes

What people should be able to do with SwiftFormatRuleStudio, the features that serve each outcome, and what is missing. **Nine of the eleven outcomes have features, and two have none:** being told when something couldn't be checked, and getting from the README to a first result. **The app can also differ from `swiftformat` without saying so,** mostly about which Swift version it formats for ([outcome 7](#7-what-the-app-shows-me-is-what-swiftformat-will-do)).

Use this page to choose what to do next, starting with [what to work on next](#what-to-work-on-next).

SwiftFormatRuleStudio is for Swift developers on a Mac whose projects use SwiftFormat, or could. Most will open it only now and then: to set up a project, to agree on a team's settings, or after an update of SwiftFormat. It helps them choose settings, and `swiftformat` still formats the code. The app [leaves that out on purpose](../../docs/audit-redesign.md#forgoing-d-applying-fixes), so no outcome here is about it.

A *feature* here is a file of *scenarios*, examples that [run as tests](README.md#reading-a-feature). Each is listed once, under the outcome it mainly serves. Passing scenarios show that the app does what its specs say, not that an outcome is met. So each outcome ends with a *met when*: how you could tell, and the evidence so far. Before that comes what falls short:

- A **gap** is something the docs promise that no scenario shows. It may work, and may have unit tests.
- A **mismatch** is something the docs, or the app's own screens, promise that isn't so. Each has an issue.
- **Not met** is where the app does what its docs say, and that isn't enough.
- An **open question** is one that nobody has decided yet. Each has an issue.

**The docs have errors of their own,** which [#59](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/59) lists. They say that you have to install SwiftFormat, though it is built in, and they never explain the Tune tab. This page uses the names on the screen: the docs' Live Preview is Preview, and their Audit tab is Impact.

**How far to trust this page.** It was written on 29 December 2026 from the docs, the features, the code and the open issues, and by trying what the docs promise. The trials ran the app's own code, without its window, on made-up projects and on copies of [swift-algorithms](https://github.com/apple/swift-algorithms), [SwiftGherkin](https://github.com/Joseph-Cursio/SwiftGherkin) and [Alamofire](https://github.com/Alamofire/Alamofire). They compared it with the `swiftformat` command of the same version, 0.62.1. Most were done once, on one Mac. What was only read in the code is marked. None of the evidence comes from another user.

## What to work on next

The most serious first, as judged from this page on 29 December 2026. The order is a suggestion.

1. **The Tune tab can save the wrong settings, or call a rule free when it isn't.** This tab tries the rules that are off, and lists those that would change nothing. Three things go wrong. Someone whose project names its Swift version only in a `.swift-version` file also gets a line for Swift 5.10, and the next `swiftformat .` reformats code for that older version: in a copy of SwiftGherkin it changed 23 of 33 files, while the app said "Already formatted". If one file has a syntax error, every rule is listed as free. And if you open another project while the tab is still trying rules, the first project's rules can be saved in the second. *Three fixes, all small: one function writes the version, and one class tries the rules.* [#81](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/81), [#58](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/58) and [#82](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/82). Presets write the same line for 5.10, and whether they should is [#95](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/95). [Outcome 4](#4-i-can-find-rules-worth-adopting-without-trying-them-one-by-one).
2. **Opening another project throws away unsaved settings.** The app doesn't ask, so someone who only wants to look at another folder loses their edits. *Fix, medium: the app has to ask before it changes the folder, which two of its tabs can do.* Quitting probably needs the same question, and wasn't tried. [#93](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/93), [outcome 6](#6-i-dont-lose-anything-that-was-in-my-settings-file).
3. **The app can say "Already formatted" for a project that `swiftformat` then changes, or list changes that it never makes.** Mostly they format for different Swift versions. Someone who trusts the app is surprised by the command, or by CI. *Fix, medium: the audit, the preview and the Tune tab each pass the version on.* [#83](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/83) and [#84](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/84) can be fixed now. *One part needs a decision first:* if a project names no Swift version, should the app use none, as the command does, or go on taking 5.10 and say so? [#85](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85), [outcome 7](#7-what-the-app-shows-me-is-what-swiftformat-will-do).
4. **Someone new isn't told how to get the app.** There is nothing to download, no user doc says so, and the first step they give, installing SwiftFormat, isn't needed. *Decision first:* until the app is in the App Store, is building it the only way to get it? *Then docs, small: a few lines in the README, the guide and the tutorial.* [#59](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/59) has the docs' part, [outcome 11](#11-i-can-get-from-the-readme-to-a-first-result-on-my-own-project).
5. **One rule or option from a newer SwiftFormat stops every audit and preview.** A rule in Alamofire's own settings does this. The app doesn't say that its SwiftFormat is older, and can't remove the line. *Decision first:* should the app leave out the rules and options it doesn't know, and say so? *Then a fix, medium: the audit and the preview would both leave them out, and the Config tab would list them.* [#87](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/87), [outcome 9](#9-i-can-upgrade-swiftformat-without-being-surprised).

## 1. I can find a rule, and see what it does to code before I turn it on

- **Features:** [finding_rules](Features/catalog/finding_rules.feature), [categories](Features/catalog/categories.feature) and [swiftformat_output](Features/catalog/swiftformat_output.feature). The last is about how the app reads what SwiftFormat prints, which every list of rules and options rests on.
- **Mismatches:**
  - The page of `wrapSingleLineComments` says to set `--max-width` and see the example change. [It doesn't](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/101). The page of `wrapArguments` says that a width wraps its long lines too, and it doesn't either.
  - `preferMinOverSorted` is [listed under Organization](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/51), because its name has "sort" in it.
- **Open question:** does `assertionFailures` [belong under Testing](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/52)?
- **Met when:** someone who wants a certain style finds the rule for it, and can say what it does. Not measured. Of the 147 rules in the list, 137 have an example that changes at once. Five have a note that says why nothing changes. Five need a setting first, which works for all but `wrapSingleLineComments`.

## 2. I can try my settings on real code without changing any file

- **Features:** [live_preview](Features/preview/live_preview.feature).
- **Mismatches:**
  - Once you open a project's file in the Preview tab, you [can't go back to your own code](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/100), though the guide says to [paste it in](../../docs/users-guide.md#the-live-preview-tab). Read in the code.
  - Code with Windows line endings shows [deleted lines that aren't there](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/98).
  - The guide says that the number above the diff is [how many lines would change](../../docs/users-guide.md#the-live-preview-tab). A changed line [counts twice](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/105). Read in the code.
- **Gap:** the preview [follows your typing](../../docs/users-guide.md#the-live-preview-tab), once you pause. It did when tried.
- **Open questions:** what should pasted code get when the project's header [has the file's name](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/99)? Today it can't be previewed at all. And should a missing line break at its end count as a change?
- **Met when:** the preview shows what `swiftformat` would make of the code, and no file changes. The scenarios show that no file changes, and say what the preview shows for small pieces of code. None compares it with what the command makes of the same code where the two should agree. Where they differ is in [outcome 7](#7-what-the-app-shows-me-is-what-swiftformat-will-do).
  - A long file takes a while: 0.9 seconds for one of 1,442 lines, and 4.5 for one of 1,956.

## 3. I can tell how much of my project would change, and where

- **Features:** [impact_report](Features/audit/impact_report.feature).
- **Mismatches:**
  - The guide says that a change in Config is [immediately reflected](../../docs/users-guide.md#the-window-at-a-glance) in the audit. The report [stays as it was](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/104) until you press Re-run, and nothing says that it is old. Read in the code.
  - Choosing another folder during an audit can show [the first folder's results](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/55) under the second one's name.
  - The guide says that rules are ranked by [how many files each would change](../../docs/users-guide.md#reading-the-report). Some are listed for files that [they don't change by themselves](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/105), because another rule acts first.
- **Gap:** settings that [aren't saved yet](../../docs/users-guide.md#reading-the-report) count in the next audit. A scenario shows it for an option, but not for a rule. It worked when tried.
- **Open question:** should a finding that SwiftFormat reports twice [count twice](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/56)?
- **Met when:** the numbers are those of `swiftformat --lint`, and come quickly enough to try one setting after another. When the settings name the Swift version, the numbers were the same on both real projects tried, 12,239 findings in one and 278 in the other. In a release build, an audit took from 0.08 seconds for the 32 files of SwiftGherkin to 4 seconds for the 343 of SwiftFormat's own code.

## 4. I can find rules worth adopting without trying them one by one

- **Features:** [free_wins](Features/tune/free_wins.feature) and [option_values](Features/tune/option_values.feature). More than a third of their scenarios are tagged as bugs or open questions.
- **Mismatches:** the user docs don't explain the Tune tab; the manual only names it in passing. These are promises that its own screen makes, such as "Enabling these changes nothing on this project today."
  - Enabling a rule can [set the project to Swift 5.10](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/81), so the next `swiftformat .` changes files.
  - A scan that is still running [fills in its results](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/82) under the next project you open.
  - A "free win" [can change code](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/89) when it acts together with another rule.
  - A file with a syntax error makes [every rule look like a free win](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/58), and a `--lint-only` line [skews the results](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/44).
  - Some suggested option values [improve nothing](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/50).
- **Open question:** should it suggest a value [that makes the rule do nothing](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/90)?
- **Met when:** someone turns on what the tab calls free, runs `swiftformat .`, and no file changes. On three real projects that were already formatted for the version that ended up in their settings, none did. For two of them that was the 5.10 that the app adds. In the third, Alamofire, a rule that the app doesn't know was taken out of the settings first. In SwiftGherkin with a `.swift-version` file, 23 of 33 files did. With no version anywhere, 17 of 57 files of swift-algorithms and 2 of 32 of SwiftGherkin [did](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85).

## 5. I can set up or change my settings without learning the file's format

- **Features:** [editing](Features/config/editing.feature) and [presets](Features/config/presets.feature). editing also shows that an edit leaves the rest of the file alone, which is [outcome 6](#6-i-dont-lose-anything-that-was-in-my-settings-file).
- **Mismatches:**
  - The guide says to set `--swift-version` in Config, and [there is no row for it](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/86), nor for `--exclude`.
  - Eight options that take any text, such as `--header`, are [closed menus](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/48), so you can't type the text.
  - With `--rules`, `all`, or a rule that is both enabled and disabled, a rule's switch [shows the wrong state](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33).
  - The app [doesn't know some defaults](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/49). So setting `--indent` back to 4, the tutorial's own example, doesn't take the line out.
- **Gaps:**
  - the [diff of what a save would write](../../docs/users-guide.md#previewing-and-saving), which followed every edit when tried;
  - [searching the options](../../docs/users-guide.md#editing-options).
- **Open question:** should a preset set [Swift 5.10](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/95) whatever version the project has?
- **Met when:** someone who has never seen a `.swiftformat` file makes one that does what they meant. Not measured.

## 6. I don't lose anything that was in my settings file

- **Features:** [saving](Features/config/saving.feature).
- **Mismatches:**
  - The docs say that Revert reads the file from the disk again. It [goes back to what was last opened or saved](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/46).
  - The docs promise a backup before each save. Two saves within a second [lose the original](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/96).
- **Not met:** opening another project [throws away unsaved changes](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/93) without asking. That it doesn't ask was read in the code.
- **Open questions:**
  - Should the app warn before a save [replaces another program's changes](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/92), such as those of a `git pull`?
  - Should a file that can't be read [open as an empty one](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/47)? Saving then replaces it. If it is a link to a file outside the project's folder, macOS lets the app neither read nor write that file, so it opens as empty and the save fails. The Config and Tune tabs then give the system's reason, but not that the file is a link. This was read in the code, and the save tried under a sandbox, but not in the app.
  - Should the app [delete old backups](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/94)? Today every save adds one to the project's folder. The docs don't say where they are, and the app can't bring one back.
  - Should Enable in the Tune tab [also save what isn't saved yet](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/107) in Config? Today it does.
- **Met when:** after any save, everything the user didn't change is still there, and what they had before can be brought back. When tried on Alamofire's file and on made-up ones, no setting was lost. One line moved: a rule that was turned on and off again ended up on another rule's `--disable` line. The old text was in a backup each time, but for two saves in the same second.

## 7. What the app shows me is what `swiftformat` will do

- **Features:** [same_as_the_command](Features/audit/same_as_the_command.feature) and [swiftformat_file](Features/config/swiftformat_file.feature).
- **Mismatches:** the manual says that the preview and the audit reflect [exactly what you've set](../../docs/reference-manual.md#9-underlying-swiftformat-commands) in the Config tab.
  - If the project also has a `.swift-version` file, the app [uses the version in that file](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/83), and the command uses the one in `.swiftformat`.
  - After `.swift-version` changes, the app [goes on using the old version](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/84) until you restart it.
  - In the Rules tab, a rule's page [formats your file for Swift 6.0](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/106), whatever version the settings name, so it can show a change that `swiftformat` won't make.
  - A folder with a comma in its name [can't be audited](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/103), though the command works inside it.
- **Gaps:**
  - in the preview and the Tune tab, that a file's [section for some files only](../../docs/reference-manual.md#7-the-swiftformat-file) is left out. In the audit it was, when tried;
  - an audit in a folder [with `*`, `?`, `[` or `{` in its path](../../docs/reference-manual.md#9-underlying-swiftformat-commands). One of each worked when tried. A part like `{a}` doesn't, as the manual says.
- **Open questions:**
  - Which Swift version should the app use [for a project that names none](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85)? Today it takes 5.10 without saying so, and lists changes that the command never makes. The docs warn of the opposite.
  - Should it say that there are [`.swiftformat` files in other folders](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/88) that it leaves out?
  - Should it warn about lines that [SwiftFormat refuses](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/45)?
- **Met when:** the app and the command agree on a real project, or the app says why they might not. They agreed on every file, line and rule in two real projects, and in about 15 made-up ones, when the settings were in one file that named the Swift version. In SwiftGherkin without a version, the app had 278 findings and the command 273.
  - The command was the same version as the app's SwiftFormat. If you or your CI run another one, they can differ: with 0.64.8, 59 findings in swift-algorithms were only in the app, and 23 only in the command.

## 8. When something couldn't be checked, I'm told so, and not that all is well

- **Features:** none of its own. Scenarios in [impact_report](Features/audit/impact_report.feature) and [live_preview](Features/preview/live_preview.feature) show an audit that fails, and code that can't be read.
- **Mismatches:**
  - The Tune tab hides an error, and [lists every rule as a free win](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/58). A syntax error does it, and so do a comma in the folder's name and a `.swift-version` file that can't be read.
  - If a later SwiftFormat gave a report that the app can't read, the audit would say ["Already formatted"](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/53). A scenario shows it with a made-up report. The built-in version doesn't do it.
  - In the Preview tab, a file that can't be read [shows the code of the file before](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/100) under its own name. Read in the code.
  - When code can't be formatted, the list below the preview says that it [already matches the rules](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/97). Read in the code.
- **Gap:** the Config tab [lists the lines it ignores](../../docs/reference-manual.md#7-the-swiftformat-file), such as `--cache`. Unit tests cover the list.
- **Not met:** a `.swift-version` file that can't be read, above the project, makes [the audit and the preview fail](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/29) with an error that doesn't say what to do.
- **Open questions:**
  - What should an audit do about [one file with a syntax error](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/58)? Today it fails for the whole project.
  - What should it say about [a folder without Swift files](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/57)? Today it says "Already formatted". It [says the same](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/103) of a folder opened through a link, though there are files to change. Whether the folder picker can give the app such a link isn't known.
- **Met when:** nothing that went wrong looks like a project without findings. Not met, as the mismatches show.

## 9. I can upgrade SwiftFormat without being surprised

- **Features:** [new_rules](Features/tune/new_rules.feature).
- **Not met:** the app has one SwiftFormat built in, 0.62.1. It can't show what a newer version would change, whichever one you have installed.
- **Open questions:**
  - Should the Tune tab show new rules [that are on by default](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/91)? They can change code after an update, as can old rules that now work differently, and the tab leaves them out without saying so.
  - What should happen to [a rule or an option from a newer SwiftFormat](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/87)? Today one such name stops every audit and preview.
- **Met when:** someone knows what a new version will change before they run it. Not measured.

## 10. I can show my team what the settings would change

- **Features:** [export](Features/audit/export.feature).
- **Gap:** choosing [where to save](../../docs/users-guide.md#exporting) the file.
- **Not met:** if the file can't be saved, the app [says nothing](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/102). Read in the code.
- **Open question:** should an exported report say [which files would change, and with which settings](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/102)? Today it has only the numbers, so nobody can tell whether their own code is affected, or compare two reports.
- **Met when:** a teammate can decide about a change from the report alone. Not measured.

## 11. I can get from the README to a first result on my own project

- **Features:** none.
- **Mismatches:**
  - The docs say that you need [SwiftFormat installed](../../docs/users-guide.md#before-you-start). [It is built in](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/59).
  - The tutorial's [first step](../../docs/tutorial.md#step-1--launch-and-confirm-detection) is to look at the status bar. A start screen without one [comes first](https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/59), and the docs don't mention it. Read in the code.
- **Gap:** building the app with [the README's command](../../README.md#build--test). It worked when tried, with a signing setting added.
- **Not met:** nothing says where to get the app. There is no release, and the README, which calls it early scaffolding, only shows how to build it. An [App Store version](../../docs/app-store-checklist.md) is planned.
- **Met when:** someone new sees their own project's audit within the [fifteen minutes](../../docs/tutorial.md) that the tutorial promises. Not measured.

Feature: Editing the .swiftformat file
  The Config and Rules tabs change the file one option or rule at a time. An edit changes as little as it can: other
  lines stay as they are, and a rule put back to its default leaves no trace. Nothing is written until it is saved.

  A default rule is one SwiftFormat runs unless it is disabled, and an opt-in rule one it runs only if it is enabled.
  A deprecated rule is off until it is enabled, like an opt-in one.

  Rule: Setting an option changes its first line

    Scenario: The first line changes in place, and later ones for the same option go
      Given the .swiftformat file:
        """
        --indent 2
        # explicit self
        --self remove
        --indent 4
        """
      When the option "indent" is set to "8"
      Then the edited file is:
        """
        --indent 8
        # explicit self
        --self remove
        """
      And there are unsaved changes

    Scenario: A list on several lines that add up goes on the first, with the comments of them all
      Given the .swiftformat file:
        """
        --acronyms ID # ours
        --indent 4
        --acronyms URL # theirs
        """
      When the option "acronyms" is set to "ID,URL,UUID"
      Then the edited file is:
        """
        --acronyms ID,URL,UUID # ours # theirs
        --indent 4
        """

    # A text field sets the option at each character.
    Scenario: Typing and deleting a character in such a list leaves nothing to save
      Given the .swiftformat file:
        """
        --acronyms ID # ours
        --indent 4
        --acronyms URL # theirs
        """
      When the option "acronyms" is set to "ID,URL,"
      Then there are unsaved changes
      When the option "acronyms" is set to "ID,URL"
      Then there is nothing to save

    Scenario: Setting an option that has its older name writes the one SwiftFormat has now
      Given the .swiftformat file:
        """
        --maxwidth 100 # wide
        --stripunusedargs closure-only
        """
      When the option "max-width" is set to "120"
      Then the edited file is:
        """
        --max-width 120 # wide
        --stripunusedargs closure-only
        """
      When the option "max-width" is set to "100"
      Then there is nothing to save

    Scenario: Setting a renamed option replaces the line with its earlier name
      Given the .swiftformat file:
        """
        --commas inline # house style
        --indent 4
        """
      When the option "trailing-commas" is set to "always"
      Then the edited file is:
        """
        --trailing-commas always # house style
        --indent 4
        """
      When the option "trailing-commas" is set to "never"
      Then there is nothing to save

    Scenario: Resetting an option removes the lines with its older name too
      Given the .swiftformat file:
        """
        --maxwidth 100
        --indent 4
        --max-width 120
        """
      When the option "max-width" is reset
      Then the edited file is:
        """
        --indent 4
        """

    # The last line has three spaces, and counts as blank.
    Scenario: A new option goes after the last line that isn't blank
      Given the .swiftformat file:
        """
        --indent 4
        # the end

           
        """
      When the option "self" is set to "insert"
      Then the edited file is:
        """
        --indent 4
        # the end
        --self insert

           
        """

    Scenario: Resetting an option removes all its lines, and leaves the comments
      Given the .swiftformat file:
        """
        # two spaces
        --indent 2
        --self remove
        --indent 4
        """
      When the option "indent" is reset
      Then the edited file is:
        """
        # two spaces
        --self remove
        """

    Scenario: Setting an option back to what it was leaves nothing to save
      Given the .swiftformat file:
        """
        --indent 4
        """
      When the option "indent" is set to "2"
      Then there are unsaved changes
      When the option "indent" is set to "4"
      Then there is nothing to save

    # It may be about the old value, but the app can't tell, and the diff shows it before saving.
    Scenario: Setting an option keeps the comment after its value
      Given the .swiftformat file:
        """
        --indent 4  # house style
        """
      When the option "indent" is set to "2"
      Then the edited file is:
        """
        --indent 2  # house style
        """

    Scenario: Setting an option keeps the quotes around its value
      Given the .swiftformat file:
        """
        --header "Copyright Acme"
        """
      When the option "header" is set to "Copyright Acme Inc"
      Then the edited file is:
        """
        --header "Copyright Acme Inc"
        """

    # The first character needs quotes, and the second doesn't. A text field sets the option at each.
    Scenario: Typing and deleting a # leaves nothing to save
      Given the .swiftformat file:
        """
        --header Acme
        """
      When the option "header" is set to "Acme #"
      And the option "header" is set to "Acme"
      Then there is nothing to save

    # Emptying a text field removes the line, so the retyped value goes on a new one.
    Scenario: A value that is deleted and typed again gets its comment and quotes back
      Given the .swiftformat file:
        """
        --header "Acme" # legal
        --indent 4
        """
      When the option "header" is reset
      And the option "header" is set to "Bo"
      Then the edited file is:
        """
        --indent 4
        --header "Bo" # legal
        """

    # Without the quotes, SwiftFormat reads #fileID as a comment, and refuses the file. "#fileID" is one of the two
    # values the app's own menu offers.
    Scenario: A value with a # is written in quotes
      Given the .swiftformat file:
        """
        --rules fileMacro
        """
      When the option "file-macro" is set to "#fileID"
      Then the edited file is:
        """
        --rules fileMacro
        --file-macro "#fileID"
        """

    Scenario: An edit leaves a [section] with a --filter alone
      Given the .swiftformat file:
        """
        --indent 4

        [Tests]
        --filter **/Tests/**
        --indent 2
        """
      When the option "indent" is set to "3"
      Then the edited file is:
        """
        --indent 3

        [Tests]
        --filter **/Tests/**
        --indent 2
        """

    Scenario: A new line goes above a [section] with a --filter, and above the comment on it
      Given the .swiftformat file:
        """
        --indent 4

        # Tests are different
        [Tests]
        --filter **/Tests/**
        --indent 2
        --disable todos
        """
      When the option "self" is set to "remove"
      And the default rule semicolons is turned off
      Then the ignored sections are "[Tests]"
      And the edited file is:
        """
        --indent 4
        --self remove
        --disable semicolons

        # Tests are different
        [Tests]
        --filter **/Tests/**
        --indent 2
        --disable todos
        """

    # SwiftFormat applies such a section to every file.
    Scenario: A [section] without a --filter is edited like the rest of the file
      Given the .swiftformat file:
        """
        --self remove

        [Spacing]
        --indent 2
        """
      When the option "indent" is set to "3"
      And the default rule semicolons is turned off
      Then the edited file is:
        """
        --self remove

        [Spacing]
        --indent 3
        --disable semicolons
        """

    # SwiftFormat takes no notice of the --disable above, as a later part has --rules.
    Scenario: A rule is turned off where a later part of the file doesn't override it
      Given the .swiftformat file:
        """
        --disable braces

        [Style]
        --rules todos, isEmpty
        """
      When the default rule todos is turned off
      Then the edited file is:
        """
        --disable braces

        [Style]
        --rules todos, isEmpty
        --disable todos
        """

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/42
    @wip
    Scenario: The first setting of an empty file is its first line
      Given the .swiftformat file:
        """
        """
      When the option "indent" is set to "2"
      Then the edited file is:
        """
        --indent 2

        """

  Rule: Typing an option's default, or nothing, removes the option

    This is what a text field does. A menu has an "(omitted)" entry for it, and writes any value chosen from it, even the
    default.

    Scenario Outline: What is typed for --max-width, and what the file then holds
      Given the .swiftformat file:
        """
        --max-width 100
        --indent 4
        """
      When "<typed>" is typed for the option "max-width", whose default is "none"
      Then the option "max-width" isn't set
      And the edited file is:
        """
        --indent 4
        """

      Examples:
        | typed |
        | none  |
        |       |

    Scenario: Spaces around what is typed are dropped
      Given the .swiftformat file:
        """
        --max-width 100
        """
      When " 120 " is typed for the option "max-width", whose default is "none"
      Then the edited file is:
        """
        --max-width 120
        """

  Rule: Turning a rule on or off adds it to a list, unless that is its default

    Scenario: An opt-in rule turned on, and a default rule turned off
      Given the .swiftformat file:
        """
        --indent 4
        """
      When the opt-in rule isEmpty is turned on
      And the default rule redundantSelf is turned off
      Then the edited file is:
        """
        --indent 4
        --enable isEmpty
        --disable redundantSelf
        """
      And the opt-in rule isEmpty is shown on
      And the default rule redundantSelf is shown off

    Scenario: A rule joins the first list of its kind
      Given the .swiftformat file:
        """
        --enable isEmpty
        --indent 4
        --enable blockComments
        """
      When the opt-in rule acronyms is turned on
      Then the edited file is:
        """
        --enable isEmpty,acronyms
        --indent 4
        --enable blockComments
        """

    Scenario: A rule put back to its default leaves every list, and an emptied line goes
      Given the .swiftformat file:
        """
        --disable redundantSelf,todos
        --indent 4
        # no todos
        --disable todos
        """
      When the default rule todos is turned on
      Then the edited file is:
        """
        --disable redundantSelf
        --indent 4
        # no todos
        """

    Scenario: Turning a rule on and off again leaves nothing to save
      Given the .swiftformat file:
        """
        --indent 4
        --enable blockComments
        """
      When the opt-in rule isEmpty is turned on
      Then there are unsaved changes
      When the opt-in rule isEmpty is turned off
      Then there is nothing to save

    Scenario: A default rule that is explicitly enabled moves to the other list
      Given the .swiftformat file:
        """
        --enable todos,isEmpty
        """
      When the default rule todos is turned off
      Then the edited file is:
        """
        --enable isEmpty
        --disable todos
        """

    Scenario: A deprecated rule turned on is enabled, and turned off again leaves nothing
      Given the .swiftformat file:
        """
        --indent 4
        """
      When the deprecated rule sortedImports is turned on
      Then the edited file is:
        """
        --indent 4
        --enable sortedImports
        """
      And the deprecated rule sortedImports is shown on
      When the deprecated rule sortedImports is turned off
      Then there is nothing to save

    Scenario: An opt-in rule that is explicitly disabled moves to the other list
      Given the .swiftformat file:
        """
        --disable isEmpty,todos
        """
      When the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        --disable todos
        --enable isEmpty
        """

    Scenario: An opt-in rule in both lists, turned on, only leaves --disable
      Given the .swiftformat file:
        """
        --enable isEmpty
        --disable isEmpty,todos
        """
      When the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        --enable isEmpty
        --disable todos
        """

    Scenario: A rule's edit leaves the lists it isn't in as they were written
      Given the .swiftformat file:
        """
        --disable redundantSelf, todos
        --disable "wrapArguments","indent"
        """
      When the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        --disable redundantSelf, todos
        --disable "wrapArguments","indent"
        --enable isEmpty
        """

    Scenario: A rule that a list has in other letter case is the same rule
      Given the .swiftformat file:
        """
        --disable SemiColons,Todos
        """
      When the default rule semicolons is turned off
      Then there is nothing to save
      When the default rule semicolons is turned on
      Then the edited file is:
        """
        --disable Todos
        """

    Scenario: A rule joins a list that has a comment after it
      Given the .swiftformat file:
        """
        --disable redundantSelf # we like self
        """
      When the default rule todos is turned off
      Then the edited file is:
        """
        --disable redundantSelf,todos # we like self
        """

    # The line may say why the rule was there, and an edit can't tell. SwiftFormat accepts a list with no rules.
    Scenario: A list emptied of its rules stays if it has a comment
      Given the .swiftformat file:
        """
        --disable todos # flaky
        """
      When the default rule todos is turned on
      Then the edited file is:
        """
        --disable # flaky
        """
      When the default rule todos is turned off
      Then there is nothing to save

    Scenario: A rule joins a list that continues on the next line
      Given the .swiftformat file:
        """
        --disable redundantSelf, \
          todos
        """
      When the default rule wrapArguments is turned off
      Then the disabled rules, in any order, are "redundantSelf, todos, wrapArguments"

    Scenario: A list on several lines keeps its lines and comments
      Given the .swiftformat file:
        """
        --disable redundantSelf, \
          semicolons, \
          todos # flaky
        """
      When the default rule wrapArguments is turned off
      And the default rule semicolons is turned on
      Then the edited file is:
        """
        --disable redundantSelf, \
          todos,wrapArguments # flaky
        """

    Scenario: A rule joins a list in a file with Windows line endings
      Given the .swiftformat file, with Windows line endings:
        """
        --disable redundantSelf
        --indent 4
        """
      When the default rule semicolons is turned off
      Then the edited file, with Windows line endings, is:
        """
        --disable redundantSelf,semicolons
        --indent 4
        """

    Scenario: A new line in a file with Windows line endings has one too
      Given the .swiftformat file, with Windows line endings:
        """
        --indent 4
        # the end
        """
      When the default rule semicolons is turned off
      And the option "self" is set to "insert"
      Then the edited file, with Windows line endings, is:
        """
        --indent 4
        # the end
        --disable semicolons
        --self insert
        """

    Scenario: A preset keeps a file's Windows line endings
      Given the .swiftformat file, with Windows line endings:
        """
        # mine
        --indent 8
        """
      When the preset Compact is applied
      Then the edited file, with Windows line endings, is:
        """
        # Compact — 2-space indentation
        --swift-version 5.10
        --indent 2
        """

  Rule: A rule is shown on when SwiftFormat would run it

    Scenario: A rule in no list is shown as its default
      Given the .swiftformat file:
        """
        --indent 4
        """
      Then the default rule redundantSelf is shown on
      And the opt-in rule isEmpty is shown off
      And the deprecated rule sortedImports is shown off

    # SwiftFormat applies --disable first and then --enable, whichever line comes first:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    @wip
    Scenario: A rule in both lists is on
      Given the .swiftformat file:
        """
        --enable semicolons
        --disable semicolons
        """
      Then the default rule semicolons is shown on

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    @wip
    Scenario: With --rules, a default rule that isn't listed is off
      Given the .swiftformat file:
        """
        --rules indent,isEmpty
        """
      Then the default rule redundantSelf is shown off

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    @wip
    Scenario: With --rules, an opt-in rule that is listed is on
      Given the .swiftformat file:
        """
        --rules indent,isEmpty
        """
      Then the opt-in rule isEmpty is shown on

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    @wip
    Scenario: --disable all turns off every rule that isn't enabled
      Given the .swiftformat file:
        """
        --disable all
        --enable indent
        """
      Then the default rule redundantSelf is shown off

    Scenario: A rule's name can be in any case
      Given the .swiftformat file:
        """
        --disable SemiColons
        """
      Then the default rule semicolons is shown off

  Rule: A preset replaces the file, and reverting brings the opened one back

    Scenario: A preset replaces everything, comments included, and isn't saved
      Given the .swiftformat file:
        """
        # mine
        --indent 8
        --exclude Pods
        """
      When the preset Compact is applied
      Then the edited file is:
        """
        # Compact — 2-space indentation
        --swift-version 5.10
        --indent 2
        """
      And there are unsaved changes

    Scenario: Reverting brings back the file as it was opened
      Given the .swiftformat file:
        """
        # mine
        --indent 8
        """
      When the preset Compact is applied
      And the edits are reverted
      Then the edited file is:
        """
        # mine
        --indent 8
        """
      And there is nothing to save

    # The reference manual, the user's guide and the tutorial say that Revert reloads the file from disk:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/46
    @undecided
    Scenario: Reverting doesn't read what another program has written since
      Given the .swiftformat file:
        """
        --indent 4
        """
      When the option "indent" is set to "2"
      And another program changes the file to:
        """
        --indent 4
        --self insert
        """
      And the edits are reverted
      Then the edited file is:
        """
        --indent 4
        """

  Rule: A project without a file starts with an empty one

    Scenario: The first settings of a project without a file
      Given no .swiftformat file
      When the option "indent" is set to "2"
      And the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        --indent 2
        --enable isEmpty
        """
      And there are unsaved changes

    # Saving then replaces the real file, and only its backup keeps what it said. Should the app say that it couldn't
    # read it?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/47
    @undecided
    Scenario: A file that can't be read is opened as an empty one
      Given a .swiftformat file that can't be read
      When the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        --enable isEmpty
        """
      And there are unsaved changes

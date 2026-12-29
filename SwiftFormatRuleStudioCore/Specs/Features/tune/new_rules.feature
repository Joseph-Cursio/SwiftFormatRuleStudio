Feature: New since a version, in the Tune tab
  After an update of SwiftFormat, the question is what it brought. The menu of the Tune tab has "All disabled rules" and
  a choice such as "New since 0.61.1" for each of some older versions. The scan then tries only rules that the older
  version didn't have, and sorts them into free wins and rules to review, as free_wins.feature describes.

  The version it compares with is the SwiftFormat that is built into the app, 0.62.1. When that changes, so do the lists
  here.

  Rule: Only the rules added since the chosen version that are off are tried

    Scenario: New since 0.61.1 tries the five rules that 0.62 added and leaves off
      Given a project with the file "Deck.swift":
        """
        let hasAce = cards.filter { $0 == "ace" }.first != nil
        """
      When Tune's menu is set to "New since 0.61.1"
      And Tune scans the project
      Then the rules tried are "preferContains, preferFirstWhere, preferFlatMap, preferMinOverSorted, wrapGuardStatementBodies"
      And the free wins are "preferContains, preferFlatMap, preferMinOverSorted, wrapGuardStatementBodies"
      And the rules to review are:
        | rule             | files | findings |
        | preferFirstWhere | 1     | 1        |

    Scenario: New since 0.60.1 also tries the two rules that 0.61 added and leaves off
      Given a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune's menu is set to "New since 0.60.1"
      And Tune scans the project
      Then the rules tried are "preferContains, preferFirstWhere, preferFlatMap, preferMinOverSorted, preferSwiftStringAPI, wrapCaseBodies, wrapGuardStatementBodies"

    # The version 0.61.1 had acronyms and semicolons. It hadn't any of the others, or listed them as deprecated.
    Scenario: New rules that are on, by default or in the file, aren't tried, nor are deprecated ones
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         preferContains (disabled)
         preferFlatMap (disabled)
         redundantProperty (deprecated)
         redundantSwiftUIGroup
         semicolons
         wrapIfStatementBodies
        """
      And a project with the file ".swiftformat":
        """
        --enable preferContains
        --disable semicolons, wrapIfStatementBodies
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune's menu is set to "New since 0.61.1"
      And Tune scans the project
      Then the rules tried are "preferFlatMap, wrapIfStatementBodies"

    # The screen says "SwiftFormat added rules since 0.61.1. Scan them against this project to see which you could adopt
    # without changing a single line." wrapIfStatementBodies is one of them. It is on by default, so it isn't tried, and
    # no screen says so, though such rules are the ones that change code after an update. Should the tab list them too?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/91
    @undecided
    Scenario: A new rule that is on by default changes a file, and the scan doesn't mention it
      Given swiftformat --rules prints:
        """
         preferContains (disabled)
         wrapIfStatementBodies
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "Deck.swift":
        """
        func deal() {
            if isOut { return }
            print("next")
        }
        """
      When Tune's menu is set to "New since 0.61.1"
      And Tune scans the project
      Then Tune counts 1 free wins, 0 to review and 1 rules scanned
      And the free wins are "preferContains"
      When "swiftformat ." is run in the project's folder
      Then the file "Deck.swift" holds:
        """
        func deal() {
            if isOut {
                return
            }
            print("next")
        }
        """

  Rule: The results are for the rules that are chosen in the menu

    Scenario: Another choice in the menu clears the results of the last one, and the next scan follows it
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         preferContains (disabled)
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune scans the project
      Then the rules tried are "acronyms, preferContains"
      When Tune's menu is set to "New since 0.61.1"
      Then Tune shows no results
      When Tune scans the project
      Then the rules tried are "preferContains"

    # Today the scan goes on, and its results appear under the new choice, with acronyms, which 0.61.1 already had.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/82
    @wip
    Scenario: A scan that ends after the menu was changed doesn't show its results under the new choice
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         preferContains (disabled)
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune starts a scan that is held up
      And Tune's menu is set to "New since 0.61.1"
      And the scan that was held up ends
      Then Tune shows no results

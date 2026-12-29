Feature: Finding a rule, and seeing what it does
  SwiftFormat has well over a hundred rules. The Rules tab lists them in sections, one for each category. It has a
  search field, an availability filter for the rules that are on or off by default, and a category filter. Opt-in rules
  are off until someone turns them on. A rule's page says what the rule does, and shows an example of it. Which category
  a rule is in, and which rules a project has on, are in features of their own.

  Rule: Search finds a rule by a part of its name or its description

    Background:
      Given a SwiftFormat with the rules:
        | rule          | category   | description                        |
        | braces        | Wrapping   | Wrap braces in the selected style. |
        | redundantSelf | Redundancy | Insert or remove explicit self.    |
        | semicolons    | Redundancy | Remove semicolons.                 |

    Scenario: A part of a name finds the rule
      When "dantSe" is typed in the search field
      Then the Rules tab lists:
        | category   | rules         |
        | Redundancy | redundantSelf |

    Scenario: A word that is only in descriptions finds the rules that have it
      When "remove" is typed in the search field
      Then the Rules tab lists:
        | category   | rules                     |
        | Redundancy | redundantSelf, semicolons |

    Scenario: Capitals don't matter, in the search or in the description
      When "WRAP braces" is typed in the search field
      Then the Rules tab lists:
        | category | rules  |
        | Wrapping | braces |

    Scenario: Spaces before and after the text don't matter
      When "  semicolons  " is typed in the search field
      Then the Rules tab lists:
        | category   | rules      |
        | Redundancy | semicolons |

    Scenario: Text that no rule has finds nothing, and the tab says so
      When "tabs" is typed in the search field
      Then the Rules tab says that no rule matches

  Rule: A rule is listed only if it passes every filter that is set

    Background:
      Given a SwiftFormat with the rules:
        | rule                      | category   | marked |
        | blankLinesAroundMark      | Spacing    |        |
        | blankLinesBetweenImports  | Imports    | opt-in |
        | redundantSelf             | Redundancy |        |
        | unusedPrivateDeclarations | Redundancy | opt-in |

    Scenario: With no filter set, rules that are on by default and opt-in rules are listed
      Then the Rules tab lists:
        | category   | rules                                    |
        | Spacing    | blankLinesAroundMark                     |
        | Redundancy | redundantSelf, unusedPrivateDeclarations |
        | Imports    | blankLinesBetweenImports                 |

    Scenario: "Default" lists the rules that are on by default
      When the availability filter is set to "Default"
      Then the Rules tab lists:
        | category   | rules                |
        | Spacing    | blankLinesAroundMark |
        | Redundancy | redundantSelf        |

    Scenario: "Opt-in" lists the rules that are off until someone turns them on
      When the availability filter is set to "Opt-in"
      Then the Rules tab lists:
        | category   | rules                     |
        | Redundancy | unusedPrivateDeclarations |
        | Imports    | blankLinesBetweenImports  |

    Scenario: A category lists only its own rules
      When the category filter is set to "Redundancy"
      Then the Rules tab lists:
        | category   | rules                                    |
        | Redundancy | redundantSelf, unusedPrivateDeclarations |

    Scenario: "All" and "All categories" bring every rule back
      When the availability filter is set to "Opt-in"
      And the category filter is set to "Redundancy"
      Then the Rules tab lists:
        | category   | rules                     |
        | Redundancy | unusedPrivateDeclarations |
      When the availability filter is set to "All"
      And the category filter is set to "All categories"
      Then the Rules tab lists:
        | category   | rules                                    |
        | Spacing    | blankLinesAroundMark                     |
        | Redundancy | redundantSelf, unusedPrivateDeclarations |
        | Imports    | blankLinesBetweenImports                 |

    Scenario: A search looks only at the rules that pass both filters
      When "blankLines" is typed in the search field
      And the availability filter is set to "Default"
      Then the Rules tab lists:
        | category | rules                |
        | Spacing  | blankLinesAroundMark |
      When the category filter is set to "Imports"
      Then the Rules tab says that no rule matches

  Rule: A deprecated rule isn't listed, even if it is searched for

    Background:
      Given a SwiftFormat with the rules:
        | rule          | category | marked     |
        | sortImports   | Imports  |            |
        | sortedImports | Imports  | deprecated |

    Scenario: Only the rule that replaced a deprecated one is listed
      Then the Rules tab lists:
        | category | rules       |
        | Imports  | sortImports |

    Scenario: The full name of a deprecated rule finds nothing
      When "sortedImports" is typed in the search field
      Then the Rules tab says that no rule matches

  Rule: The sections are in a fixed order, and the rules in each are in the order of the alphabet

    Scenario: The order of the list stays the same, whatever order SwiftFormat has the rules in
      Given a SwiftFormat with the rules:
        | rule            | category     |
        | yodaConditions  | Idiomatic    |
        | noGuardInTests  | Testing      |
        | todos           | Comments     |
        | sortImports     | Imports      |
        | markTypes       | Organization |
        | unusedArguments | Redundancy   |
        | redundantSelf   | Redundancy   |
        | semicolons      | Redundancy   |
        | braces          | Wrapping     |
        | indent          | Spacing      |
      Then the Rules tab lists:
        | category     | rules                                      |
        | Spacing      | indent                                     |
        | Wrapping     | braces                                     |
        | Redundancy   | redundantSelf, semicolons, unusedArguments |
        | Organization | markTypes                                  |
        | Imports      | sortImports                                |
        | Comments     | todos                                      |
        | Testing      | noGuardInTests                             |
        | Idiomatic    | yodaConditions                             |

  Rule: A rule's page says what the rule does, and which options tune it

    Background:
      Given the SwiftFormat that is built into the app

    Scenario: No rule in the list is without a description
      Then the Rules tab lists 147 rules, each with a description

    Scenario: The page of a rule has the options that tune it
      When the rule redundantSelf is selected
      Then the rule's details are:
        | detail      | shown                                         |
        | name        | redundantSelf                                 |
        | category    | Redundancy                                    |
        | marked      |                                               |
        | description | Insert/remove explicit self where applicable. |
        | options     | --self, --self-required                       |

    Scenario: The page of an opt-in rule says that it is one
      When the rule isEmpty is selected
      Then the rule's details are:
        | detail      | shown                                             |
        | name        | isEmpty                                           |
        | category    | Idiomatic                                         |
        | marked      | opt-in                                            |
        | description | Prefer isEmpty over comparing count against zero. |
        | options     |                                                   |

  Rule: A rule's example shows the rule at work, or something says why it doesn't

    Background:
      Given the SwiftFormat that is built into the app

    # A note stands in for an example that would show nothing, and says why. The five hints here name an option that the
    # example needs before it changes. Other rules have hints too, but their examples change at once.
    Scenario: The example of every rule changes, but for five with a note and five with a hint
      Then the example of every listed rule changes, but for:
        | rule                   | shown |
        | linebreakAtEndOfFile   | note  |
        | linebreaks             | note  |
        | trailingSpace          | note  |
        | wrap                   | hint  |
        | wrapAttributes         | hint  |
        | fileHeader             | hint  |
        | headerFileName         | note  |
        | wrapSingleLineComments | hint  |
        | fileMacro              | note  |
        | urlMacro               | hint  |

    Scenario: Without any settings, the example of a rule shows what it does by default
      When the rule semicolons is selected
      Then the rule's example changes like this:
        """
          func configure() {
        -     let width = 100;
        +     let width = 100
              let height = 50; let area = width * height
              print(area)
          }
        """

    Scenario: The example of fileHeader changes once there is a header, as its hint says
      Given the .swiftformat file:
        """
        --header "Copyright Acme Corp."
        """
      When the rule fileHeader is selected
      Then the rule's example changes like this:
        """
        + // Copyright Acme Corp.
        +
          import Foundation

          struct Foo {}
        """

    Scenario: The example of urlMacro changes once there is a macro, as its hint says
      Given the .swiftformat file:
        """
        --url-macro "#URL,URLFoundation"
        """
      When the rule urlMacro is selected
      Then the rule's example changes like this:
        """
        - let endpoint = URL(string: "https://example.com")!
        + import URLFoundation
        +
        + let endpoint = #URL("https://example.com")
        """

    # The hint says "Set --max-width (e.g. 50) to wrap the long trailing comment." The rule's page has no such option,
    # as SwiftFormat doesn't list it for this rule, so the example doesn't use the one in the settings either. It stays
    # as it is, whatever the width.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/101
    @wip
    Scenario: The example of wrapSingleLineComments wraps once there is a width, as its hint says
      Given the .swiftformat file:
        """
        --max-width 50
        """
      When the rule wrapSingleLineComments is selected
      Then the rule's example changes like this:
        """
        - let x = 1 // a very long trailing comment that should wrap once a maximum width is configured here
        + let x = 1 // a very long trailing comment that
        + // should wrap once a maximum width is configured
        + // here
        """

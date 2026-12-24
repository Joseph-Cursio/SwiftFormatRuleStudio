Feature: The category of a rule
  SwiftFormat has no categories. The app gives each rule one, to group and filter the Rules tab: from its own table, or,
  for a rule the table doesn't have, from words in the rule's name.

  Rule: The table decides, whatever the name suggests

    Scenario: Rules in the table
      Then the rules are in the categories:
        | rule                  | category     | decided by |
        | indent                | Spacing      | table      |
        | braces                | Wrapping     | table      |
        | unusedArguments       | Redundancy   | table      |
        | markTypes             | Organization | table      |
        | blankLineAfterImports | Imports      | table      |
        | spaceAroundComments   | Comments     | table      |
        | noGuardInTests        | Testing      | table      |
        | trailingCommas        | Idiomatic    | table      |

    # The reference manual says that Testing is for test-specific rules. This one changes assert(false) and
    # precondition(false) in any code. Should it be Idiomatic?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/52
    @undecided
    Scenario: assertionFailures is a testing rule
      Then the rules are in the categories:
        | rule              | category | decided by |
        | assertionFailures | Testing  | table      |

  Rule: The name decides for a rule the table doesn't have

    Scenario: The words the app looks for
      These are made-up names, as a later SwiftFormat might add.

      Then the rules are in the categories:
        | rule                  | category     | decided by |
        | redundantFoo          | Redundancy   | name       |
        | unusedFoo             | Redundancy   | name       |
        | fooImports            | Imports      | name       |
        | fooInTests            | Testing      | name       |
        | fooComments           | Comments     | name       |
        | fooDocs               | Comments     | name       |
        | fooHeader             | Comments     | name       |
        | fooTodos              | Comments     | name       |
        | sortFoo               | Organization | name       |
        | organizeFoo           | Organization | name       |
        | markFoo               | Organization | name       |
        | fooModifierOrder      | Organization | name       |
        | fooAccessControl      | Organization | name       |
        | hoistFoo              | Organization | name       |
        | wrapFoo               | Wrapping     | name       |
        | fooBraces             | Wrapping     | name       |
        | fooOnSameLine         | Wrapping     | name       |
        | singleSpaceAfterComma | Spacing      | name       |
        | blankFoo              | Spacing      | name       |
        | indentFoo             | Spacing      | name       |
        | fooLinebreaks         | Spacing      | name       |
        | consecutiveFoo        | Spacing      | name       |
        | brandNewRule          | Idiomatic    | name       |

    # "redundant" and "unused" count only at the start of a name, and the other words anywhere.
    Scenario: With two such words, the first in that order wins
      Then the rules are in the categories:
        | rule                | category     | decided by |
        | unusedImports       | Redundancy   | name       |
        | removeUnusedImports | Imports      | name       |
        | sortTestImports     | Imports      | name       |
        | sortTestCases       | Testing      | name       |
        | testFileHeader      | Testing      | name       |
        | indentComments      | Comments     | name       |
        | sortDocs            | Comments     | name       |
        | sortWrappedLines    | Organization | name       |
        | wrapBlankLines      | Wrapping     | name       |

    # The rule replaces sorted().first with min(). It is in SwiftFormat 0.62.1, but not in the table, which is for
    # 0.61:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/51
    @wip
    Scenario: preferMinOverSorted is an idiomatic rule
      Then the rules are in the categories:
        | rule                | category  |
        | preferMinOverSorted | Idiomatic |

    # "space" is in Namespaces, "test" in Latest and "mark" in benchmark. Should only whole words count, singular or
    # plural?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/51
    @undecided
    Scenario: A word can be found inside another
      Then the rules are in the categories:
        | rule             | category     | decided by |
        | preferNamespaces | Spacing      | name       |
        | preferLatestAPI  | Testing      | name       |
        | benchmarkNames   | Organization | name       |

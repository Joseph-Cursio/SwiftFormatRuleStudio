Feature: What SwiftFormat says about its rules and options
  The app has no list of its own of SwiftFormat's rules and options. It reads what the linked SwiftFormat prints for
  --rules, --ruleinfo and --options. The texts here are short ones in the same form; no scenario runs SwiftFormat.

  Rule: --rules names every rule, and marks those that are off

    Scenario: A bare name is a default rule, (disabled) an opt-in one
      Given swiftformat --rules prints:
        """

         acronyms (disabled)
         andOperator
         redundantProperty (deprecated)

        """
      Then the rules are:
        | rule              | marked     |
        | acronyms          | opt-in     |
        | andOperator       |            |
        | redundantProperty | deprecated |

    Scenario: Default rules are on, and opt-in rules off
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         andOperator
        """
      Then the rules are:
        | rule        | by default |
        | acronyms    | off        |
        | andOperator | on         |

    # SwiftFormat 0.64.8 prints these. The app links an older version, but can run the installed one instead.
    Scenario: Newer versions mark default rules too, and say "by default"
      Given swiftformat --rules prints:
        """
         acronyms (disabled by default)
         andOperator (enabled by default)
         redundantProperty (deprecated)
        """
      Then the rules are:
        | rule              | marked     | by default |
        | acronyms          | opt-in     | off        |
        | andOperator       |            | on         |
        | redundantProperty | deprecated | off        |

    # SwiftFormat has every deprecated rule off until it is enabled, but marks it (deprecated) in place of (disabled).
    Scenario: Deprecated rules are off
      Given swiftformat --rules prints:
        """
         redundantProperty (deprecated)
        """
      Then the rules are:
        | rule              | by default |
        | redundantProperty | off        |

    # The parser's comment says that it skips "any non-rule content". SwiftFormat prints none here, so no user sees it:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/60
    @undecided
    Scenario: A line that starts with a letter is a rule, whatever it says, and any other isn't
      Given swiftformat --rules prints:
        """
        Running SwiftFormat...
         --flag
         1abc
         indent
        """
      Then the rules are:
        | rule    | marked |
        | Running |        |
        | indent  |        |

  Rule: --ruleinfo describes a rule, with its options and examples

    Scenario: The description, the options, and the example up to the next prose
      Given swiftformat --ruleinfo redundantSelf prints:
        """

        redundantSelf

        Insert/remove explicit self
        where applicable.

        Options:

        --self             Explicit self: "insert", "remove" (default) or "init-only"
        --self-required    Comma-delimited list of functions

        Examples:

        - self.baz = 42
        + baz = 42

        - self.x()
        + x()
          y()

        In the rare case of autoclosures, self is required.

        - foo(self.bar)
        + foo(bar)
        """
      Then the rule is redundantSelf, described as "Insert/remove explicit self where applicable."
      And its options are "--self, --self-required"
      And its example is:
        """
        - self.baz = 42
        + baz = 42

        - self.x()
        + x()
          y()
        """

    Scenario: A rule with only a description
      Given swiftformat --ruleinfo specifiers prints:
        """

        specifiers

        Use consistent ordering for member modifiers.

        """
      Then the rule is specifiers, described as "Use consistent ordering for member modifiers."
      And its options are ""
      And it has no example

    # SwiftFormat 0.64.8 prints that line. --rules says the same, which is where the app reads it.
    Scenario: Whether the rule is on by default isn't part of the description
      Given swiftformat --ruleinfo andOperator prints:
        """

        andOperator

        Prefer comma over && in if, guard or while conditions.
        (enabled by default)

        Examples:

        - if true && true {
        + if true, true {
        """
      Then the rule is andOperator, described as "Prefer comma over && in if, guard or while conditions."

    # The parser's comment calls the example a before/after one in diff form. No user sees this either, as the app shows
    # examples of its own for these rules:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/60
    @undecided
    Scenario: A line of text before the first example is taken as part of it
      Given swiftformat --ruleinfo redundantNilInit prints:
        """

        redundantNilInit

        Remove/insert redundant nil default value (Optional vars are nil by default).

        Options:

        --nil-init         Explicit nil init value for Optional properties: "remove" (default) or "insert"

        Examples:

        `--nil-init remove`

        - var foo: Int? = nil
        + var foo: Int?

        `--nil-init insert`

        - var foo: Int?
        + var foo: Int? = nil
        """
      Then its example is:
        """
        `--nil-init remove`

        - var foo: Int? = nil
        + var foo: Int?
        """

    Scenario: For all rules at once, a description follows each rule's name
      Given swiftformat --ruleinfo, for the rules "acronyms, indent", prints:
        """

        acronyms

        Capitalize acronyms when the first character is capitalized.
        (disabled by default)

        Options:

        --acronyms         Acronyms to auto-capitalize. Defaults to "ID,URL,UUID"

        indent

        Indent code in accordance
        with the scope level.

        mystery

        A rule the app wasn't told of.

        """
      Then the descriptions are:
        | rule     | description                                                  |
        | acronyms | Capitalize acronyms when the first character is capitalized. |
        | indent   | Indent code in accordance with the scope level.              |

  Rule: --options describes every option, and its values and default are read from the wording

    Scenario: The kinds of option
      Given swiftformat --options prints:
        """

        --acronyms         Acronyms to auto-capitalize. Defaults to "ID,URL,UUID"
        --allman           Use Allman indentation style: "true" or "false" (default)
        --category-mark    Template for category mark comments. Defaults to "MARK: %c"
        --organize-types   Declarations to organize (default: class,actor,struct,enum)
        --class-threshold  Minimum line count to organize class body. Defaults to 0
        --self             Explicit self: "insert", "remove" (default) or "init-only"
        --sorted-patterns  List of patterns to sort alphabetically without :sort mark

        """
      Then the options are:
        | option            | kind        | values                    | default                 |
        | --acronyms        | list        |                           | ID,URL,UUID             |
        | --allman          | boolean     | true, false               | false                   |
        | --category-mark   | string      |                           | MARK: %c                |
        | --organize-types  | list        |                           | class,actor,struct,enum |
        | --class-threshold | integer     |                           | 0                       |
        | --self            | enumeration | insert, remove, init-only | remove                  |
        | --sorted-patterns | list        |                           | (none)                  |

    Scenario: A long name's description is on the next line
      Given swiftformat --options prints:
        """
        --allow-partial-wrapping
                           Allow partial argument wrapping: "true" (default) or "false"
        --bare
        """
      Then the options are:
        | option                   | kind    | default | summary                                                      |
        | --allow-partial-wrapping | boolean | true    | Allow partial argument wrapping: "true" (default) or "false" |
        | --bare                   | string  | (none)  |                                                              |

    Scenario: A quoted text with a colon isn't a value
      Given swiftformat --options prints:
        """
        --line-after-marks Insert blank line after "MARK:": "true" (default) or "false"
        """
      Then the options are:
        | option             | kind    | values      | default |
        | --line-after-marks | boolean | true, false | true    |

    # The real default is 4, but SwiftFormat's text doesn't say so. This issue lists the others:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/49
    Scenario: An option whose default isn't stated has none
      Given swiftformat --options prints:
        """
        --indent           Number of spaces to indent, or "tab" to use tabs
        """
      Then the options are:
        | option   | kind   | values | default |
        | --indent | string |        | (none)  |

    # The app shows an enumeration as a menu of its values, so a header's text can't be entered:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/48
    @wip
    Scenario: An option that also takes any text isn't a closed list of values
      Given swiftformat --options prints:
        """
        --header           Header comments: "strip", "ignore" (default), or the text you wish use
        """
      Then the options are:
        | option   | kind   | default |
        | --header | string | ignore  |

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/49
    @wip
    Scenario: A default of true makes a boolean
      Given swiftformat --options prints:
        """
        --group-blank-lines
                           Require a blank line after each subgroup. Default: true
        """
      Then the options are:
        | option              | kind    | values      | default |
        | --group-blank-lines | boolean | true, false | true    |

    # SwiftFormat's default here is the value called "default", but its text doesn't mark it as it does others. Should
    # the app take it to be?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/49
    @undecided
    Scenario: A value called "default" isn't read as the default
      Given swiftformat --options prints:
        """
        --wrap-ternary     Ternary expression wrapping: "default" (wrap if needed) or "before-operators"
        """
      Then the options are:
        | option         | kind        | values                    | default |
        | --wrap-ternary | enumeration | default, before-operators | (none)  |

Feature: The .swiftformat file
  A project's .swiftformat file is a list of command-line arguments, one directive to a line. The app reads it into
  options and rule lists, to show them, and into the arguments it passes to SwiftFormat for the preview and the audit.
  It keeps every line as it was written, so that a file nobody edited is written back unchanged.

  The app should read a file as SwiftFormat 0.62.1, the version it links, reads it. Scenarios tagged
  as @wip or @undecided show where it is known not to.

  Rule: The last line for an option wins, but rule lists and lists whose order doesn't matter add up

    Scenario: Later options win, and every --disable line counts
      Given the .swiftformat file:
        """
        # house style
        --indent 4
        --disable redundantSelf, trailingCommas
        --indent 2
        --disable wrapArguments
        """
      When it is parsed
      Then the option "indent" is "2"
      And the disabled rules, in any order, are "redundantSelf, trailingCommas, wrapArguments"
      And serializing it gives back the same text

    Scenario: Spaces, an empty place and a repeated name in a rule list change nothing
      Given the .swiftformat file:
        """
        --enable  isEmpty , ,blockComments,
        --enable isEmpty
        """
      When it is parsed
      Then the enabled rules, in any order, are "blockComments, isEmpty"
      And the disabled rules, in any order, are ""
      And serializing it gives back the same text

    Scenario: --rules is an allowlist, in the order it is written
      Given the .swiftformat file:
        """
        --rules indent,redundantSelf,braces
        """
      When it is parsed
      Then the allowlist is "indent, redundantSelf, braces"
      And the enabled rules, in any order, are ""

    Scenario: Without a --rules line there is no allowlist
      Given the .swiftformat file:
        """
        --enable isEmpty
        """
      When it is parsed
      Then there is no allowlist

    Scenario: Several --rules lines make one allowlist
      Given the .swiftformat file:
        """
        --rules semicolons
        --rules redundantSelf
        """
      When it is parsed
      Then the allowlist is "semicolons, redundantSelf"

    # Which lists these are is SwiftFormat's choice, and the app has the same ones.
    Scenario: The lines of a list whose order doesn't matter add up
      Given the .swiftformat file:
        """
        --acronyms ID
        --acronyms URL
        """
      When it is parsed
      Then the option "acronyms" is "ID,URL"
      And serializing it gives back the same text

    Scenario: The last line of a list whose order matters wins
      Given the .swiftformat file:
        """
        --modifier-order public,override
        --modifier-order override,public
        """
      When it is parsed
      Then the option "modifier-order" is "override,public"

  Rule: A directive is a name, and a value up to the end of the line

    Scenario: A value keeps its inner spaces, and an option can have none
      Given the .swiftformat file:
        """
        --header Copyright Acme\nAll rights reserved
          --acronyms
        """
      When it is parsed
      Then the option "header" is "Copyright Acme\nAll rights reserved"
      And the option "acronyms" is ""
      And the option "indent" isn't set
      And serializing it gives back the same text

    Scenario: A comment after a value isn't part of it
      Given the .swiftformat file:
        """
        --indent 2 # two spaces
        --disable redundantSelf, todos # we like self, and to-dos
        """
      When it is parsed
      Then the option "indent" is "2"
      And the disabled rules, in any order, are "redundantSelf, todos"
      And serializing it gives back the same text

    Scenario: Quotes around a value aren't part of it
      Given the .swiftformat file:
        """
        --header "Copyright {year} Acme"
        --disable "redundantSelf, todos"
        """
      When it is parsed
      Then the option "header" is "Copyright {year} Acme"
      And the disabled rules, in any order, are "redundantSelf, todos"
      And serializing it gives back the same text

    Scenario: A # in quotes or after a backslash starts no comment
      Given the .swiftformat file:
        """
        --file-macro "#fileID" # not #file
        --header Ticket \#12
        """
      When it is parsed
      Then the command-line arguments are:
        | --file-macro |
        | #fileID      |
        | --header     |
        | Ticket #12   |
      And serializing it gives back the same text

    Scenario: A backslash at the end of a line continues the directive on the next
      Given the .swiftformat file:
        """
        --disable \
          semicolons, \
          redundantSelf
        """
      When it is parsed
      Then the disabled rules, in any order, are "redundantSelf, semicolons"

    Scenario: A file with Windows line endings is written back with them
      Given the .swiftformat file, with Windows line endings:
        """
        # house style
        --indent 2

        --disable semicolons
        """
      When it is parsed
      Then serializing it gives back the same text

    Scenario: A Windows line ending isn't part of a value
      Given the .swiftformat file, with Windows line endings:
        """
        --indent 2
        --disable "semicolons,todos"
        --self remove # explicitly
        """
      When it is parsed
      Then the option "indent" is "2"
      And the disabled rules, in any order, are "semicolons, todos"
      And the option "self" is "remove"

    # SwiftFormat takes the older names, without hyphens, as the ones it has now.
    Scenario: An option's older spelling is the same option
      Given the .swiftformat file:
        """
        --stripunusedargs closure-only
        """
      When it is parsed
      Then the option "strip-unused-args" is "closure-only"
      And serializing it gives back the same text

    Scenario: The name of an option or a directive can be in any case
      Given the .swiftformat file:
        """
        --Max-Width 100
        --SwiftVersion 6.0
        --Disable todos
        """
      When it is parsed
      Then the option "max-width" is "100"
      And the option "swift-version" is "6.0"
      And the disabled rules, in any order, are "todos"
      And serializing it gives back the same text

    # SwiftFormat still takes the names of options it has renamed, and applies them last.
    Scenario: The earlier name of a renamed option wins over its current one
      Given the .swiftformat file:
        """
        --wrap-elements before-first
        --wrap-collections after-first
        """
      When it is parsed
      Then the option "wrap-collections" is "before-first"
      And the command-line arguments are:
        | --wrap-collections |
        | before-first       |
      And serializing it gives back the same text

    # --trailing-commas has no "inline", but --commas still does.
    Scenario: A value that only an option's earlier name has is shown as the current one
      Given the .swiftformat file:
        """
        --commas inline
        """
      When it is parsed
      Then the option "trailing-commas" is "never"

    Scenario: The last line for an option counts, with or without its hyphens
      Given the .swiftformat file:
        """
        --max-width 120
        --maxwidth 100
        """
      When it is parsed
      Then the option "max-width" is "100"

  Rule: Comments, blank lines and lines the app doesn't know are kept, and set nothing

    # The second blank line has three spaces.
    Scenario: Comments, blank lines and lines of only spaces
      Given the .swiftformat file:
        """
        # house style

           
          # --indent 2
        #--disable semicolons
        """
      When it is parsed
      Then the option "indent" isn't set
      And the disabled rules, in any order, are ""
      And serializing it gives back the same text

    # SwiftFormat refuses this file: "Unknown option 'indent' in configuration file." The app leaves the line out
    # without a word, so its preview works and the command line doesn't. Should it say so?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/45
    @undecided
    Scenario: A line without a leading -- is ignored
      Given the .swiftformat file:
        """
        indent 2
        --disable semicolons
        """
      When it is parsed
      Then the option "indent" isn't set
      And the command-line arguments are:
        | --disable  |
        | semicolons |
      And serializing it gives back the same text

    # SwiftFormat refuses this file too, as it takes the tab as part of the option's name. The doc string has a tab
    # between --indent and 2:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/45
    @undecided
    Scenario: A tab can come before a value
      Given the .swiftformat file:
        """
        --indent	2
        """
      When it is parsed
      Then the option "indent" is "2"
      And serializing it gives back the same text

    # Here it is the other way round: SwiftFormat accepts this file, and indents by 2.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/45
    @undecided
    Scenario: A line with one hyphen is ignored
      Given the .swiftformat file:
        """
        -indent 2
        """
      When it is parsed
      Then the option "indent" isn't set
      And serializing it gives back the same text

  Rule: A [section] with a --filter is only for some files, so it is ignored

    The app has one set of settings for every file.

    Scenario: The settings of a [section] with a --filter aren't the project's
      Given the .swiftformat file:
        """
        --indent 4

        [Tests]
        --filter **/Tests/**
        --indent 2
        --disable todos
        """
      When it is parsed
      Then the ignored sections are "[Tests]"
      And the option "indent" is "4"
      And the disabled rules, in any order, are ""
      And the command-line arguments are:
        | --indent |
        | 4        |
      And serializing it gives back the same text

    Scenario: The settings of a [section] without a --filter are the project's
      Given the .swiftformat file:
        """
        --indent 4

        [Rules]
        --disable todos
        """
      When it is parsed
      Then the ignored sections are ""
      And the option "indent" is "4"
      And the disabled rules, in any order, are "todos"
      And serializing it gives back the same text

  Rule: A later part of the file overrides an earlier one

    The lines above the first section are a part, and so is each section without a --filter. SwiftFormat reads each on
    its own. Of the options, only --exclude and --unexclude add up.

    Scenario: A later part's list replaces an earlier one's
      Given the .swiftformat file:
        """
        --acronyms ID
        --indent 4

        [Style]
        --acronyms URL
        """
      When it is parsed
      Then the option "acronyms" is "URL"
      And the option "indent" is "4"

    Scenario: A rule that a later part disables is no longer enabled
      Given the .swiftformat file:
        """
        --enable isEmpty, blockComments

        [Style]
        --disable isEmpty
        """
      When it is parsed
      Then the enabled rules, in any order, are "blockComments"
      And the disabled rules, in any order, are "isEmpty"

    Scenario: A later allowlist clears the rule lists above it
      Given the .swiftformat file:
        """
        --enable isEmpty
        --disable braces

        [Style]
        --rules todos
        """
      When it is parsed
      Then the allowlist is "todos"
      And the enabled rules, in any order, are ""
      And the disabled rules, in any order, are ""

  Rule: The arguments for SwiftFormat are the file's directives, in order

    Scenario: Every directive is passed, and comments and blank lines aren't
      Given the .swiftformat file:
        """
        # house style
        --indent 4
        --disable redundantSelf, todos

        --acronyms
        --rules indent,braces
        --indent 2
        """
      When it is parsed
      Then the command-line arguments are:
        | --indent            |
        | 4                   |
        | --disable           |
        | redundantSelf,todos |
        | --acronyms          |
        |                     |
        | --rules             |
        | indent,braces       |
        | --indent            |
        | 2                   |

    # Without the empty argument, SwiftFormat would go back to the header "old".
    Scenario: An option with no value replaces an earlier line's
      Given the .swiftformat file:
        """
        --header old
        --header ""
        """
      When it is parsed
      Then the command-line arguments are:
        | --header |
        | old      |
        | --header |
        |          |

    # On its own, --rules asks SwiftFormat's command line to list its rules rather than to format. In a project's file
    # SwiftFormat takes it as no allowlist.
    Scenario: A rule list with no rules is left out
      Given the .swiftformat file:
        """
        --rules
        --indent 2
        """
      When it is parsed
      Then the command-line arguments are:
        | --indent |
        | 2        |

    # SwiftFormat refuses a file with an option meant only for its command line. Passed on, this one would have the
    # live preview write the formatted code to the path in the file.
    Scenario: An option meant only for the command line isn't passed
      Given the .swiftformat file:
        """
        --output /tmp/formatted.swift
        --indent 2
        """
      When it is parsed
      Then the command-line arguments are:
        | --indent |
        | 2        |
      And serializing it gives back the same text

    # SwiftFormat ignores case, takes a name without its hyphens, and completes a flag with one hyphen, even where
    # another option's value should be: -o is --output.
    Scenario Outline: However SwiftFormat lets it be written
      Given the .swiftformat file:
        """
        <line>
        --indent 2
        """
      When it is parsed
      Then the command-line arguments are:
        | --indent |
        | 2        |

      Examples:
        | line                 |
        | --OUTPUT /tmp/a      |
        | --dryrun             |
        | --header -o          |
        | --disable --version  |

    # SwiftFormat runs git to fill these in, and git doesn't run in the App Sandbox. Passed on, a header with the
    # author fails every audit: "Failed to apply {author} template in file header as required info is unavailable".
    # "ignore" leaves headers alone. With nothing passed instead, an earlier --header line would count.
    Scenario Outline: A header that SwiftFormat needs git for is passed as "ignore"
      Given the .swiftformat file:
        """
        --header strip
        --header <header>
        """
      When it is parsed
      Then the command-line arguments are:
        | --header |
        | strip    |
        | --header |
        | ignore   |
      And serializing it gives back the same text

      Examples:
        | header                            |
        | {author}                          |
        | Written by {author.name}, {year}. |
        | Mail {author.email}               |
        | Created {created}                 |
        | (c) {created.year}                |

    Scenario: A header without them is passed
      Given the .swiftformat file:
        """
        --header {file}, {year}
        """
      When it is parsed
      Then the command-line arguments are:
        | --header       |
        | {file}, {year} |

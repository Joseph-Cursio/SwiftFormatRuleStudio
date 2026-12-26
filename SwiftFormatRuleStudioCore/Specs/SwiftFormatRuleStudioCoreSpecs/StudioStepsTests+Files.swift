/// The scenarios about reading a `.swiftformat` file, each of which says something false.
extension StudioStepsTests {
    static let failingForFiles: [FailingCase] = [
        FailingCase(
            "an option with another value",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the option "indent" is "2"

            """#,
            failsAt: "the option \"indent\" is",
            saying: "actual:   4"
        ),
        FailingCase(
            "an option that isn't set",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the option "self" is "remove"

            """#,
            failsAt: "the option \"self\" is",
            saying: "Those set are: indent."
        ),
        FailingCase(
            "an option that is set after all",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the option "indent" isn't set

            """#,
            failsAt: "the option \"indent\" isn't",
            saying: "is set, to \"4\""
        ),
        FailingCase(
            "a rule missing from the enabled ones",
            #"""
            Given the .swiftformat file:
              """
              --enable isEmpty,acronyms
              """
            When it is parsed
            Then the enabled rules, in any order, are "isEmpty"

            """#,
            failsAt: "the enabled rules",
            saying: "[\"acronyms\", \"isEmpty\"]"
        ),
        FailingCase(
            "a rule missing from the disabled ones",
            #"""
            Given the .swiftformat file:
              """
              --disable todos,braces
              """
            When it is parsed
            Then the disabled rules, in any order, are "todos"

            """#,
            failsAt: "the disabled rules",
            saying: "[\"braces\", \"todos\"]"
        ),
        FailingCase(
            "an allowlist in another order",
            #"""
            Given the .swiftformat file:
              """
              --rules indent,braces
              """
            When it is parsed
            Then the allowlist is "braces, indent"

            """#,
            failsAt: "the allowlist is",
            saying: "[\"indent\", \"braces\"]"
        ),
        FailingCase(
            "an allowlist where there is none",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the allowlist is ""

            """#,
            failsAt: "the allowlist is",
            saying: "There is no allowlist."
        ),
        FailingCase(
            "no allowlist where there is one",
            #"""
            Given the .swiftformat file:
              """
              --rules indent
              """
            When it is parsed
            Then there is no allowlist

            """#,
            failsAt: "there is no allowlist",
            saying: "[\"indent\"]"
        ),
        FailingCase(
            "a section that isn't ignored",
            #"""
            Given the .swiftformat file:
              """
              [Tests]
              --indent 4
              """
            When it is parsed
            Then the ignored sections are "[Tests]"

            """#,
            failsAt: "the ignored sections are",
            saying: "[]"
        ),
        FailingCase(
            "an edited file that isn't the same text",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            Then serializing it gives back the same text

            """#,
            failsAt: "serializing it",
            saying: "| --indent 2 |"
        ),
        FailingCase(
            "an argument left out",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the command-line arguments are:
              | --indent |

            """#,
            failsAt: "the command-line arguments",
            saying: "the feature has 1 row, and the result has 2 rows"
        ),
        FailingCase(
            "a check before the file is open",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            Then the option "indent" is "4"

            """#,
            failsAt: "the option \"indent\" is",
            saying: "isn't open yet"
        ),
        FailingCase(
            "a scenario with no file",
            """
            When it is parsed

            """,
            failsAt: "it is parsed",
            saying: "No .swiftformat file yet"
        ),
        FailingCase(
            "a scenario with two files",
            """
            Given no .swiftformat file
            And a .swiftformat file that can't be read

            """,
            failsAt: "a .swiftformat file that",
            saying: "has already said"
        ),
        FailingCase(
            "a rule that isn't enabled",
            #"""
            Given the .swiftformat file:
              """
              --enable isEmpty
              """
            When it is parsed
            Then the enabled rules, in any order, are "isEmpty, acronyms"

            """#,
            failsAt: "the enabled rules",
            saying: "[\"isEmpty\"]"
        ),
        FailingCase(
            "a rule that isn't disabled",
            #"""
            Given the .swiftformat file:
              """
              --disable todos
              """
            When it is parsed
            Then the disabled rules, in any order, are "todos, braces"

            """#,
            failsAt: "the disabled rules",
            saying: "[\"todos\"]"
        ),
        FailingCase(
            "another argument",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the command-line arguments are:
              | --indent |
              | 2        |

            """#,
            failsAt: "the command-line arguments",
            saying: "+ | 4"
        ),
        FailingCase(
            "an argument too many",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When it is parsed
            Then the command-line arguments are:
              | --indent |
              | 4        |
              | --self   |

            """#,
            failsAt: "the command-line arguments",
            saying: "the result has 2 rows"
        ),
    ]
}

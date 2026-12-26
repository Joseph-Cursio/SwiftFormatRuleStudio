/// The scenarios about editing a `.swiftformat` file, each of which says something false.
extension StudioStepsTests {
    static let failingForEdits: [FailingCase] = [
        FailingCase(
            "another edited file",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            Then the edited file is:
              """
              --indent 4
              """

            """#,
            failsAt: "the edited file is",
            saying: "+ | --indent 2 |"
        ),
        FailingCase(
            "plain line endings where there are Windows ones",
            #"""
            Given the .swiftformat file, with Windows line endings:
              """
              # a
              # b
              """
            When it is parsed
            Then the edited file is:
              """
              # a
              # b
              """

            """#,
            failsAt: "the edited file is",
            saying: "| # a\\r |"
        ),
        FailingCase(
            "Windows line endings where there are none",
            #"""
            Given the .swiftformat file:
              """
              # a
              # b
              """
            When it is parsed
            Then the edited file, with Windows line endings, is:
              """
              # a
              # b
              """

            """#,
            failsAt: "the edited file, with Windows",
            saying: "| # a\\r |"
        ),
        FailingCase(
            "unsaved changes where there are none",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the option "indent" is set to "4"
            Then there are unsaved changes

            """#,
            failsAt: "there are unsaved changes",
            saying: "There is nothing to save."
        ),
        FailingCase(
            "nothing to save where there is something",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            Then there is nothing to save

            """#,
            failsAt: "there is nothing to save",
            saying: "--indent 2"
        ),
        FailingCase(
            "a default rule in the wrong state",
            #"""
            Given the .swiftformat file:
              """
              --disable todos
              """
            Then the default rule todos is shown on

            """#,
            failsAt: "the default rule todos",
            saying: "is shown off"
        ),
        FailingCase(
            "an opt-in rule in the wrong state",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            Then the opt-in rule isEmpty is shown on

            """#,
            failsAt: "the opt-in rule isEmpty",
            saying: "is shown off"
        ),
        FailingCase(
            "a deprecated rule in the wrong state",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            Then the deprecated rule sortedImports is shown on

            """#,
            failsAt: "the deprecated rule sortedImports",
            saying: "is shown off"
        ),
        FailingCase(
            "a state that is neither on nor off",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            Then the opt-in rule isEmpty is shown enabled

            """#,
            failsAt: "the opt-in rule isEmpty",
            saying: "not \"enabled\""
        ),
        FailingCase(
            "a preset there isn't",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the preset Tidy is applied

            """#,
            failsAt: "the preset Tidy",
            saying: "There is no preset \"Tidy\"."
        ),
        FailingCase(
            "reverting a file that isn't open",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the edits are reverted

            """#,
            failsAt: "the edits are reverted",
            saying: "isn't open yet"
        ),
        FailingCase(
            "a line the edited file doesn't have",
            #"""
            Given the .swiftformat file:
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            Then the edited file is:
              """
              --indent 2
              --self remove
              """

            """#,
            failsAt: "the edited file is",
            saying: "the result has 1 row"
        ),
    ]
}

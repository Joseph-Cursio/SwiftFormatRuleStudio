/// The scenarios about the live preview, each of which says something false.
extension StudioStepsTests {
    static let failingForPreview: [FailingCase] = [
        FailingCase(
            "other formatted output",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then the formatted output is:
              """
              let a = 1;
              """

            """#,
            failsAt: "the formatted output is",
            saying: "+ | let a = 1  |"
        ),
        FailingCase(
            "formatted output of code that has an error",
            #"""
            When this code is pasted into the Preview tab:
              """
              func a() {
              """
            Then the formatted output is:
              """
              func a() {}
              """

            """#,
            failsAt: "the formatted output is",
            saying: "The preview has no result."
        ),
        FailingCase(
            "a line missing from the preview's diff",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then the preview's diff is:
              """
              + let a = 1
              """

            """#,
            failsAt: "the preview's diff is",
            saying: "+ | - let a = 1; |"
        ),
        FailingCase(
            "a preview before any code is shown",
            #"""
            Given no .swiftformat file
            Then the preview's diff is:
              """
                let a = 1
              """

            """#,
            failsAt: "the preview's diff is",
            saying: "The Preview tab shows no code yet"
        ),
        FailingCase(
            "code that isn't formatted after all",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then the preview says that the code is already formatted

            """#,
            failsAt: "the preview says",
            saying: "The preview has changes:\n- let a = 1;\n+ let a = 1"
        ),
        FailingCase(
            "code with an error, said to be formatted",
            #"""
            When this code is pasted into the Preview tab:
              """
              func a() {
              """
            Then the preview says that the code is already formatted

            """#,
            failsAt: "the preview says",
            saying: "The preview has no result."
        ),
        FailingCase(
            "another line for a rule that was triggered",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then the rules triggered are:
              | line | rule       |
              | 2    | semicolons |

            """#,
            failsAt: "the rules triggered are",
            saying: "+ | 1    | semicolons |"
        ),
        FailingCase(
            "a rule that was triggered after all",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then no rules are triggered

            """#,
            failsAt: "no rules are triggered",
            saying: "+ | 1 | semicolons |"
        ),
        FailingCase(
            "an error where there is none",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1
              """
            Then the preview shows an error that mentions "Unexpected"

            """#,
            failsAt: "the preview shows an error",
            saying: "The preview shows no error. Its state is formatted."
        ),
        FailingCase(
            "an error in another place",
            #"""
            When this code is pasted into the Preview tab:
              """
              func a() {
              """
            Then the preview shows an error that mentions "at 9:9"

            """#,
            failsAt: "the preview shows an error",
            saying: "Unexpected end of file at 2:1"
        ),
        FailingCase(
            "a diff where there should be none",
            #"""
            When this code is pasted into the Preview tab:
              """
              let a = 1;
              """
            Then the preview has no diff and no formatted output

            """#,
            failsAt: "the preview has no diff",
            saying: "The preview has a diff:\n- let a = 1;"
        ),
    ]
}

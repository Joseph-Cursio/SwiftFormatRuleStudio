/// The scenarios about saving the file and the presets, each of which says something false.
extension StudioStepsTests {
    static let failingForSaving: [FailingCase] = [
        FailingCase(
            "other lines in a file",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            Then the file ".swiftformat" has the lines:
              """
              --indent 4
              --self remove
              """

            """#,
            failsAt: "the file",
            saying: "the feature has 2 rows, and the result has 1 row"
        ),
        FailingCase(
            "Windows line endings where there are none",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            Then the file ".swiftformat", with Windows line endings, holds:
              """
              --indent 4
              """

            """#,
            failsAt: "the file",
            saying: "- | --indent 4\\r |"
        ),
        FailingCase(
            "a line break where there should be none",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            Then the last line of the file ".swiftformat" has no line break after it

            """#,
            failsAt: "the last line",
            saying: "ends with a line break"
        ),
        FailingCase(
            "a backup where there is none",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            Then a backup of the file holds:
              """
              --indent 4
              """

            """#,
            failsAt: "a backup",
            saying: "There is no backup."
        ),
        FailingCase(
            "a backup that holds the new text",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            And the changes are saved
            Then a backup of the file holds:
              """
              --indent 2
              """

            """#,
            failsAt: "a backup",
            saying: "No backup holds that. They hold:\n--indent 4"
        ),
        FailingCase(
            "a backup left out of the files",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            And the changes are saved
            Then the project's files, with * for what differs each time, are ".swiftformat"

            """#,
            failsAt: "the project's files",
            saying: "[\".swiftformat\", \".swiftformat.*.backup\"]"
        ),
        FailingCase(
            "a failure where the save worked",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            When the option "indent" is set to "2"
            And the changes are saved
            Then the save fails, with a message that names the file ".swiftformat"

            """#,
            failsAt: "the save fails",
            saying: "The save didn't fail."
        ),
        FailingCase(
            "another file in the message",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            And the project's folder can't be written to
            When the option "indent" is set to "2"
            And the changes are saved
            Then the save fails, with a message that names the file ".swiftformat.*.tmp"

            """#,
            failsAt: "the save fails",
            saying: "actual:   [\".swiftformat\"]"
        ),
        FailingCase(
            "no error where the save failed",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            And the file ".swiftformat" is locked
            When the option "indent" is set to "2"
            And the changes are saved
            Then no error is shown

            """#,
            failsAt: "no error",
            saying: "The app shows"
        ),
        FailingCase(
            "a folder that can be written to already",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            When the project's folder can be written to again

            """#,
            failsAt: "the project's folder",
            saying: "can be written to already"
        ),
        FailingCase(
            "a link to a file that isn't there",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            And the file "A.swift" is a symbolic link to "B.swift"

            """#,
            failsAt: "the file",
            saying: "The project has no file B.swift."
        ),
        FailingCase(
            "two saves in one second with other edits pending",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 4
              """
            When the option "self" is set to "remove"
            And the option "indent" is set to "2" and saved, then to "3" and saved, in the same second

            """#,
            failsAt: "the option \"indent\"",
            saying: "There are unsaved changes"
        ),
    ]
}

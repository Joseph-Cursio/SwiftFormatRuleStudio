/// The scenarios about a project in a real folder, each of which says something false.
extension StudioStepsTests {
    static let failingForProjects: [FailingCase] = [
        FailingCase(
            "a save with nothing to save",
            #"""
            Given a project with the file ".swiftformat":
              """
              --indent 2
              """
            When the project is opened
            And the changes are saved

            """#,
            failsAt: "the changes are saved",
            saying: "The Save button is off"
        ),
        FailingCase(
            "a report for an audit that SwiftFormat itself makes",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1
              """
            And SwiftFormat fails, saying "no"
            When the project is audited

            """#,
            failsAt: "the project is audited",
            saying: "no step can say what it prints"
        ),
        FailingCase(
            "the arguments of an audit that SwiftFormat itself makes",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1
              """
            When the project is audited
            Then SwiftFormat was run with:
              | --indent 2 |

            """#,
            failsAt: "SwiftFormat was run with:",
            saying: "No stand-in was run"
        ),
        FailingCase(
            "other text in a file",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1
              """
            Then the file "A.swift" holds:
              """
              let a = 2
              """

            """#,
            failsAt: "the file",
            saying: "+ | let a = 1 |"
        ),
        FailingCase(
            "a file that isn't there",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1
              """
            Then the file "B.swift" holds:
              """
              let a = 1
              """

            """#,
            failsAt: "the file",
            saying: "The project has no file B.swift. It has A.swift."
        ),
        FailingCase(
            "a hidden file left out",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1
              """
            And a project with the file ".swiftformat":
              """
              --indent 2
              """
            Then the project's files are "A.swift"

            """#,
            failsAt: "the project's files are",
            saying: "[\".swiftformat\", \"A.swift\"]"
        ),
        FailingCase(
            "a changed file left out",
            #"""
            Given a project with the file "A.swift":
              """
              let a = 1;
              """
            When "swiftformat ." is run in the project's folder
            Then it changes the files ""

            """#,
            failsAt: "it changes the files",
            saying: "[\"A.swift\"]"
        ),
    ]
}

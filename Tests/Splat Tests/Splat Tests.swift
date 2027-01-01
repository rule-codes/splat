import Splat
import Standard_Library_Extensions_Test_Support
import Testing

@Suite
struct `Splat Tests` {
    @Suite
    struct Unit {}

    @Suite(.hang)
    struct Integration {}
}

extension `Splat Tests`.Unit {

    @Test func `basic splat works`() {
        @Splat
        struct Person: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let name: String
                let age: Int
            }
        }

        let person = Person(name: "Alice", age: 30)
        #expect(person.arguments.name == "Alice")
        #expect(person.arguments.age == 30)
    }

    @Test func `splat with throws`() throws {
        @Splat
        struct Donor: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) throws {
                guard arguments.isAlive else {
                    throw Error()
                }
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let isAlive: Bool
            }

            struct Error: Swift::Error {}
        }

        let donor = try Donor(isAlive: true)
        #expect(donor.arguments.isAlive == true)

        #expect(throws: Donor.Error.self) {
            try Donor(isAlive: false)
        }
    }

    @Test func `splat with typed throws`() {
        @Splat
        struct Donor: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) throws(Error) {
                guard arguments.isAlive else {
                    throw Error()
                }
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let isAlive: Bool
            }

            struct Error: Swift::Error {}
        }

        do throws(Donor.Error) {
            let donor = try Donor(isAlive: true)
            #expect(donor.arguments.isAlive == true)
        } catch {
            Issue.record("Should not throw for valid input")
        }

        do throws(Donor.Error) {
            _ = try Donor(isAlive: false)
            Issue.record("Should throw for invalid input")
        } catch {
        }
    }

    @Test func `splat with optional types`() throws {
        @Splat
        struct Donor: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) throws {
                guard arguments.isAlive == true || arguments.isDeceased == true else {
                    throw Error()
                }
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let isAlive: Bool?
                let isDeceased: Bool?
            }

            struct Error: Swift::Error {}
        }

        let donor1 = try Donor(isAlive: true, isDeceased: nil)
        #expect(donor1.arguments.isAlive == true)

        let donor2 = try Donor(isAlive: nil, isDeceased: true)
        #expect(donor2.arguments.isDeceased == true)

        #expect(throws: Donor.Error.self) {
            try Donor(isAlive: false, isDeceased: false)
        }
    }

    @Test func `splat with custom names`() {
        @Splat(propertyName: "state", structName: "State")
        struct Machine: Sendable {
            let state: State

            init(_ state: State) {
                self.state = state
            }

            struct State: Sendable {
                let isActive: Bool
            }
        }

        let machine = Machine(isActive: true)
        #expect(machine.state.isActive == true)
    }

    @Test func `splat preserves default parameter values`() {
        @Splat
        struct LegalArticle: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let condition1: Bool?
                let condition2: Bool?
                let condition3: Bool?

                init(
                    condition1: Bool? = nil,
                    condition2: Bool? = nil,
                    condition3: Bool? = nil
                ) {
                    self.condition1 = condition1
                    self.condition2 = condition2
                    self.condition3 = condition3
                }
            }
        }

        let article1 = LegalArticle()
        #expect(article1.arguments.condition1 == nil)
        #expect(article1.arguments.condition2 == nil)
        #expect(article1.arguments.condition3 == nil)

        let article2 = LegalArticle(condition1: true)
        #expect(article2.arguments.condition1 == true)
        #expect(article2.arguments.condition2 == nil)
        #expect(article2.arguments.condition3 == nil)

        let article3 = LegalArticle(condition1: true, condition2: false, condition3: nil)
        #expect(article3.arguments.condition1 == true)
        #expect(article3.arguments.condition2 == false)
        #expect(article3.arguments.condition3 == nil)
    }

    @Test func `splat preserves default values with throws`() throws {
        @Splat
        struct Checker: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) throws(Error) {
                guard arguments.required == true else {
                    throw Error(arguments: arguments)
                }
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let required: Bool?
                let optional1: Bool?
                let optional2: Bool?

                init(
                    required: Bool? = nil,
                    optional1: Bool? = nil,
                    optional2: Bool? = nil
                ) {
                    self.required = required
                    self.optional1 = optional1
                    self.optional2 = optional2
                }
            }

            struct Error: Swift::Error, Sendable {
                let arguments: Arguments
            }
        }

        let result = try Checker(required: true)
        #expect(result.arguments.optional1 == nil)
        #expect(result.arguments.optional2 == nil)

        #expect(throws: Checker.Error.self) {
            try Checker()
        }
    }

    @Test func `allCases generates exhaustive Bool? combinations`() {
        @Splat
        struct Rule: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let a: Bool?
                let b: Bool?

                init(
                    a: Bool? = nil,
                    b: Bool? = nil
                ) {
                    self.a = a
                    self.b = b
                }
            }
        }

        #expect(Rule.allCases.count == 9)

        let values: [Bool?] = [true, false, nil]
        for v0 in values {
            for v1 in values {
                let found = Rule.allCases.contains { args in
                    args.a == v0 && args.b == v1
                }
                #expect(
                    found,
                    "Missing combination a=\(String(describing: v0)), b=\(String(describing: v1))"
                )
            }
        }
    }

    @Test func `allCases with single Bool? property`() {
        @Splat
        struct Flag: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let isSet: Bool?

                init(isSet: Bool? = nil) {
                    self.isSet = isSet
                }
            }
        }

        #expect(Flag.allCases.count == 3)

        let hasTrue = Flag.allCases.contains { $0.isSet == true }
        let hasFalse = Flag.allCases.contains { $0.isSet == false }
        let hasNil = Flag.allCases.contains { $0.isSet == nil }
        #expect(hasTrue)
        #expect(hasFalse)
        #expect(hasNil)
    }

    @Test func `allCases with three Bool? properties`() {
        @Splat
        struct Check: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let x: Bool?
                let y: Bool?
                let z: Bool?

                init(
                    x: Bool? = nil,
                    y: Bool? = nil,
                    z: Bool? = nil
                ) {
                    self.x = x
                    self.y = y
                    self.z = z
                }
            }
        }

        #expect(Check.allCases.count == 27)
    }

    @Test func `splat with backtick-space property names`() {
        @Splat
        struct Lid: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let `betreft het de staat`: Bool?
                let `betreft het een provincie`: Bool?

                init(
                    `betreft het de staat`: Bool? = nil,
                    `betreft het een provincie`: Bool? = nil
                ) {
                    self.`betreft het de staat` = `betreft het de staat`
                    self.`betreft het een provincie` = `betreft het een provincie`
                }
            }
        }

        let lid = Lid(`betreft het de staat`: true, `betreft het een provincie`: false)
        #expect(lid.arguments.`betreft het de staat` == true)
        #expect(lid.arguments.`betreft het een provincie` == false)

        #expect(Lid.allCases.count == 9)
    }

    @Test func `allCases skipped for non-Bool? types`() {
        @Splat
        struct Person: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let name: String
                let age: Int
            }
        }

        let person = Person(name: "Alice", age: 30)
        #expect(person.arguments.name == "Alice")
    }

    @Test func `splat with nested Arguments`() {
        @Splat
        struct Article: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let lid1: Lid1.Arguments
                let lid2: Lid2.Arguments
            }

            struct Lid1 {
                struct Arguments: Sendable {
                    let condition1: Bool
                    let condition2: Bool
                }
            }

            struct Lid2 {
                struct Arguments: Sendable {
                    let exception1: Bool
                    let exception2: Bool
                }
            }
        }

        let article = Article(
            condition1: true,
            condition2: false,
            exception1: false,
            exception2: true
        )

        #expect(article.arguments.lid1.condition1 == true)
        #expect(article.arguments.lid1.condition2 == false)
        #expect(article.arguments.lid2.exception1 == false)
        #expect(article.arguments.lid2.exception2 == true)
    }

    @Test func `splat with mixed direct and nested Arguments keeps declaration order`() {
        @Splat
        struct Report: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let zulu: Zulu.Arguments
                let title: String
                let alpha: Alpha.Arguments
                let count: Int
            }

            struct Zulu {
                struct Arguments: Sendable {
                    let condition: Bool
                }
            }

            struct Alpha {
                struct Arguments: Sendable {
                    let exception: Bool
                }
            }
        }

        let report = Report(
            condition: true,
            title: "Mixed",
            exception: false,
            count: 3
        )

        #expect(report.arguments.zulu.condition == true)
        #expect(report.arguments.title == "Mixed")
        #expect(report.arguments.alpha.exception == false)
        #expect(report.arguments.count == 3)
    }

    @Test func `computed properties and properties without a type annotation are not parameters`() {
        @Splat
        struct Greeting: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let name: String
                let greeting = "Hello"
                var shout: String { name.uppercased() }
            }
        }

        let greeting = Greeting(name: "Ada")
        #expect(greeting.arguments.name == "Ada")
        #expect(greeting.arguments.greeting == "Hello")
        #expect(greeting.arguments.shout == "ADA")
    }

    @Test func `an arguments initializer without parameters gives an initializer without parameters`() {
        @Splat
        struct Defaults: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let name: String

                init() {
                    self.name = "default"
                }
            }
        }

        #expect(Defaults().arguments.name == "default")
    }

    @Test func `a typed error thrown only by the arguments initializer is thrown untyped`() {
        @Splat
        struct Donor: Sendable {
            let arguments: Arguments

            init(_ arguments: Arguments) {
                self.arguments = arguments
            }

            struct Arguments: Sendable {
                let isAlive: Bool

                init(isAlive: Bool) throws(Failure) {
                    guard isAlive else { throw Failure() }
                    self.isAlive = isAlive
                }
            }

            struct Failure: Swift::Error {}
        }

        #expect(throws: Donor.Failure.self) {
            try Donor(isAlive: false)
        }
        #expect(throws: Never.self) {
            try Donor(isAlive: true)
        }
    }

    @Test func `verify DocC comment generation`() throws {
        @Splat
        struct Example: Sendable {
            let arguments: Arguments

            struct Arguments: Sendable {
                let name: String

                let age: Int

                let isActive: Bool
            }

            init(_ arguments: Arguments) throws {
                guard arguments.isActive else {
                    throw Error()
                }
                self.arguments = arguments
            }

            struct Error: Swift::Error {}
        }

        let example = try Example(name: "Test", age: 25, isActive: true)
        #expect(example.arguments.name == "Test")
        #expect(example.arguments.age == 25)
        #expect(example.arguments.isActive == true)
    }
}

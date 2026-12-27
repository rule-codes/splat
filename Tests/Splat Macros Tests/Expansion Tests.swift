import SwiftParser
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import Testing

@testable import Splat_Macros

@Suite
enum `Expansion Tests` {
    static func expansion(of source: String) throws -> String {
        let file = Parser.parse(source: source)
        let declaration = try #require(file.statements.compactMap { $0.item.as(StructDeclSyntax.self) }.first)
        let attribute = try #require(declaration.attributes.compactMap { $0.as(AttributeSyntax.self) }.first)
        return try Splat.expansion(
            of: attribute,
            providingMembersOf: declaration,
            conformingTo: [],
            in: BasicMacroExpansionContext()
        ).map(\.description).joined(separator: "\n")
    }
}

extension `Expansion Tests` {
    @Suite
    struct `The arguments struct` {
        @Test
        func `a type without the arguments struct does not compile`() {
            #expect(throws: Splat.Error.self) {
                try `Expansion Tests`.expansion(
                    of: """
                        @Splat(structName: "Options")
                        struct Person {
                            let arguments: Arguments
                            struct Arguments { let name: String }
                        }
                        """
                )
            }
        }

        @Test
        func `the property name does not choose the struct`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat(propertyName: "options")
                    struct Person {
                        let options: Arguments
                        struct Options { let ignored: Int }
                        struct Arguments { let name: String }
                    }
                    """
            )
            #expect(expansion.contains("name: `name`"))
            #expect(!expansion.contains("ignored"))
        }

        @Test
        func `the missing struct is named`() {
            #expect(
                Splat.Error.noTargetStruct("Options").description == "@Splat requires a nested struct named 'Options'"
            )
        }
    }
}

extension `Expansion Tests` {
    @Suite
    struct `The generated initializer` {
        @Test
        func `it is discardable only when the type stores nothing but the arguments`() throws {
            let only = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Effect {
                        let arguments: Arguments
                        struct Arguments { let name: String }
                    }
                    """
            )
            let more = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Value {
                        let arguments: Arguments
                        let output: Int
                        struct Arguments { let name: String }
                    }
                    """
            )
            #expect(only.hasPrefix("@discardableResult"))
            #expect(!more.contains("@discardableResult"))
        }

        @Test
        func `it uses the typed error of the type's first throwing initializer, written from Self`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Donor {
                        let arguments: Arguments
                        init(_ arguments: Arguments) throws(Failure) { self.arguments = arguments }
                        init(other arguments: Arguments) throws(Other) { self.arguments = arguments }
                        struct Arguments { let name: String }
                    }
                    """
            )
            #expect(expansion.contains("throws(Self.Failure)"))
            #expect(!expansion.contains("Other"))
        }

        @Test
        func `a typed error of the arguments struct alone becomes an untyped throws`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Donor {
                        let arguments: Arguments
                        init(_ arguments: Arguments) { self.arguments = arguments }
                        struct Arguments {
                            let name: String
                            init(name: String) throws(Failure) { self.name = name }
                        }
                    }
                    """
            )
            #expect(expansion.contains(") throws {"))
            #expect(!expansion.contains("throws("))
        }
    }
}

extension `Expansion Tests` {
    @Suite
    struct `Doc comments` {
        @Test
        func `the arguments initializer's docs win over field docs, and the type is the last resort`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Person {
                        let arguments: Arguments
                        /// Makes a person.
                        /// - Throws: When the person is not alive.
                        init(_ arguments: Arguments) throws { self.arguments = arguments }
                        struct Arguments {
                            /// The field's own name doc.
                            let name: String
                            /// The age in years.
                            let age: Int
                            let height: Double
                            /// Makes the arguments.
                            /// - Parameters:
                            ///   - name: The full name.
                            init(name: String, age: Int, height: Double) {
                                self.name = name
                                self.age = age
                                self.height = height
                            }
                        }
                    }
                    """
            )
            #expect(expansion.contains("/// Makes the arguments."))
            #expect(expansion.contains("///   - name: The full name."))
            #expect(!expansion.contains("The field's own name doc."))
            #expect(expansion.contains("///   - age: The age in years."))
            #expect(expansion.contains("///   - height: Double"))
            #expect(expansion.contains("/// - Throws: When the person is not alive."))
        }
    }
}

extension `Expansion Tests` {
    @Suite
    struct `The exact text` {
        @Test
        func `an optional Bool in either spelling gives every combination`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Rule {
                        let arguments: Arguments
                        struct Arguments {
                            let first: Bool?
                            let second: Optional<Bool>
                        }
                    }
                    """
            )
            #expect(
                expansion == """
                    @discardableResult
                    /// Initializer that takes each property of ``Arguments`` separately.
                    ///
                    /// This initializer provides direct parameter access without explicitly creating
                    /// a ``Arguments`` instance.
                    ///
                    /// - Parameters:
                    ///   - first: Bool?
                    ///   - second: Optional<Bool>
                    public init(
                        `first`: Bool?,
                        `second`: Optional<Bool>
                    ) {
                        self.init(Arguments(
                            first: `first`, second: `second`
                        ))
                    }
                    public static let allCases: [Arguments] = {
                        let _v: [Bool?] = [true, false, nil]
                        return _v.flatMap { v0 in
                        _v.map { v1 in
                            Arguments(first: v0, second: v1)
                        }
                    }
                    }()
                    """
            )
        }

        @Test(arguments: ["Bool", "Int?", "Optional<Int>", "Array<Bool>", "Result<Bool, Bool>", "[Bool]"])
        func `any other type gives no combinations`(type: String) throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Rule {
                        let arguments: Arguments
                        struct Arguments {
                            let first: Bool?
                            let second: \(type)
                        }
                    }
                    """
            )
            #expect(!expansion.contains("allCases"))
        }

        @Test
        func `an optional Bool of a nested arguments struct gives no combinations`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Rule {
                        let arguments: Arguments
                        struct Arguments { let part: Part.Arguments }
                        struct Part {
                            struct Arguments { let first: Bool? }
                        }
                    }
                    """
            )
            #expect(!expansion.contains("allCases"))
        }

        @Test
        func `nested arguments, defaults, throws and names that need backticks`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Report {
                        let arguments: Arguments
                        let output: Int
                        /** Checks the report.
                         *  - Throws: When it is empty.
                         */
                        init(_ arguments: Arguments) throws(Failure) {}
                        init(other: Int) {}
                        struct Arguments {
                            let `a title`: String
                            let part: `Part`.Arguments
                            let `1st`: Int
                            let _x1: Int
                            let far: Elsewhere.Arguments
                            init(
                                `a title`: String = "none",
                                part: Part.Arguments,
                                `1st`: Int,
                                _x1: Int = 1,
                                far: Elsewhere.Arguments
                            ) {}
                        }
                        struct Other {}
                        struct Part {
                            struct Ignored {}
                            struct Arguments {
                                let inner: Inner.Arguments
                                let size: Int
                            }
                        }
                        struct Inner {
                            struct Arguments { let depth: Int }
                        }
                    }
                    """
            )
            #expect(
                expansion == """
                    /// Initializer that takes each property of ``Arguments`` separately.
                    ///
                    /// This initializer provides direct parameter access without explicitly creating
                    /// a ``Arguments`` instance.
                    ///
                    /// - Parameters:
                    ///   - a title: String
                    ///   - depth: Int
                    ///   - size: Int
                    ///   - 1st: Int
                    ///   - _x1: Int
                    ///   - far: Elsewhere.Arguments
                    /// - Throws: When it is empty.
                    public init(
                        `a title`: String = "none",
                        `depth`: Int,
                        `size`: Int,
                        `1st`: Int,
                        `_x1`: Int = 1,
                        `far`: Elsewhere.Arguments
                    ) throws(Self.Failure) {
                        try self.init(Arguments(
                            `a title`: `a title`,
                            part: .init(inner: .init(depth: `depth`),
                            size: `size`),
                            `1st`: `1st`, _x1: `_x1`, far: `far`
                        ))
                    }
                    """
            )
        }

        @Test
        func `an arguments initializer without parameters`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat(structName: "Options")
                    struct Defaults {
                        let arguments: Options
                        init(_ arguments: Options) throws(Failure) {}
                        struct Options {
                            let name: String
                            init() { name = "" }
                        }
                    }
                    """
            )
            #expect(
                expansion == """
                    @discardableResult
                    /// Initializer that creates a ``Options`` instance with default values.
                    public init() throws(Self.Failure) {
                        try self.init(Options())
                    }
                    """
            )
        }

        @Test
        func `the docs of the arguments initializer in a block comment`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Person {
                        let arguments: Arguments
                        init(_ arguments: Arguments) throws {}
                        struct Arguments {
                            /** The age.
                             * In years.
                             */
                            let age: Int
                            let name: String
                            let height: Double
                            /**
                             * Makes the arguments.
                             * In one step.
                             * - Parameters:
                             * nobody reads this line
                             *   - name: The name:
                             *     in full.
                             *   - no colon
                             *   - height: The height.
                             */
                            init(age: Int, name: String, height: Double) {}
                        }
                    }
                    """
            )
            #expect(
                expansion == """
                    @discardableResult
                    /// Makes the arguments.
                    /// In one step.
                    ///
                    /// - Parameters:
                    ///   - age: The age.
                    ///     In years.
                    ///   - name: The name:
                    ///     in full.
                    ///   - height: The height.
                    /// - Throws: Error if initialization fails.
                    public init(
                        `age`: Int,
                        `name`: String,
                        `height`: Double
                    ) throws {
                        try self.init(Arguments(
                            age: `age`, name: `name`, height: `height`
                        ))
                    }
                    """
            )
        }

        @Test
        func `an arguments initializer whose docs name only parameters`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Person {
                        let arguments: Arguments
                        struct Arguments {
                            let age: Int
                            /// - Parameters:
                            ///   - age: The age.
                            init(age: Int) {}
                        }
                    }
                    """
            )
            #expect(
                expansion == """
                    @discardableResult
                    /// Initializer that takes each property of ``Arguments`` separately.
                    ///
                    /// This initializer provides direct parameter access without explicitly creating
                    /// a ``Arguments`` instance.
                    ///
                    /// - Parameters:
                    ///   - age: The age.
                    public init(
                        `age`: Int
                    ) {
                        self.init(Arguments(
                            age: `age`
                        ))
                    }
                    """
            )
        }
    }
}

extension `Expansion Tests` {
    @Suite
    struct `Arguments structs that hold each other` {
        @Test
        func `an arguments struct that holds itself stays one parameter`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Tree {
                        let arguments: Arguments
                        struct Arguments { let node: Node.Arguments }
                        struct Node {
                            struct Arguments { let child: Node.Arguments }
                        }
                    }
                    """
            )
            #expect(expansion.contains("node: .init(child: `child`)"))
            #expect(expansion.contains("`child`: Node.Arguments"))
        }

        @Test
        func `two arguments structs that hold each other stop at the first repeat`() throws {
            let expansion = try `Expansion Tests`.expansion(
                of: """
                    @Splat
                    struct Tree {
                        let arguments: Arguments
                        struct Arguments { let left: Left.Arguments }
                        struct Left {
                            struct Arguments { let right: Right.Arguments }
                        }
                        struct Right {
                            struct Arguments { let back: Left.Arguments }
                        }
                    }
                    """
            )
            #expect(expansion.contains("left: .init(right: .init(back: `back`))"))
            #expect(expansion.contains("`back`: Left.Arguments"))
        }
    }
}

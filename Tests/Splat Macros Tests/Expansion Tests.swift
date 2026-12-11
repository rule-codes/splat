import SwiftParser
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import Testing

@testable import Splat_Macros

enum `Expansion Tests` {}

extension `Expansion Tests` {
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

import SwiftSyntax
import SwiftSyntaxMacros

@frozen public struct Splat {}

extension Splat: MemberMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        try declarations(of: node, in: declaration).map { DeclSyntax(stringLiteral: $0) }
    }

    private static func declarations(
        of node: AttributeSyntax,
        in declaration: some DeclGroupSyntax
    ) throws(Splat.Error) -> [String] {
        let structName = literal(labeled: "structName", of: node) ?? "Arguments"
        let propertyName = literal(labeled: "propertyName", of: node) ?? "arguments"

        guard let target = declaration.nested(named: structName) else {
            throw Splat.Error.noTargetStruct(structName)
        }

        let properties = Property.all(of: target, in: declaration)
        let throwing = declaration.initializers.filter { $0.throwsClause != nil }
        let isThrowing = !throwing.isEmpty || target.initializers.contains { $0.throwsClause != nil }
        let effects =
            if let type = throwing.first?.throwsClause?.type {
                "throws(Self.\(type.trimmed)) "
            } else {
                isThrowing ? "throws " : ""
            }
        let isDiscardable = declaration.storedVariables
            .flatMap(\.bindings)
            .compactMap { $0.pattern.as(IdentifierPatternSyntax.self) }
            .allSatisfy { $0.identifier.unquoted == propertyName }
        let attribute = isDiscardable ? "@discardableResult\n" : ""
        let call = "\(isThrowing ? "try " : "")self.init"

        guard !properties.isEmpty else {
            return [
                """
                \(attribute)/// Initializer that creates a ``\(structName)`` instance with default values.
                public init() \(effects){
                    \(call)(\(structName)())
                }
                """
            ]
        }

        let documentation = Documentation(target.initializers.first?.leadingTrivia ?? [])
        let summary =
            documentation.summary
                ?? """
                Initializer that takes each property of ``\(structName)`` separately.
                ///
                /// This initializer provides direct parameter access without explicitly creating
                /// a ``\(structName)`` instance.
                """
        let parameterDocs = properties.map { property in
            let doc = documentation.parameters[property.name] ?? property.doc ?? property.type.trimmedDescription
            return "///   - \(property.name): \(doc)\n"
        }.joined()
        let throwsDoc =
            isThrowing
            ? "/// - Throws: \(throwing.lazy.compactMap { Documentation.thrown($0.leadingTrivia) }.first ?? "Error if initialization fails.")\n"
            : ""

        let initializer = """
            \(attribute)/// \(summary)
            ///
            /// - Parameters:
            \(parameterDocs)\(throwsDoc)public init(
                \(properties.map(\.parameter).joined(separator: ",\n    "))
            ) \(effects){
                \(call)(\(structName)(
                    \(Property.arguments(properties.map { ($0.ancestry[...], $0.name) }))
                ))
            }
            """
        return [initializer] + Cases.generate(properties: properties, structName: structName)
    }

    private static func literal(labeled label: String, of node: AttributeSyntax) -> String? {
        node.arguments?.as(LabeledExprListSyntax.self)?
            .first { $0.label?.text == label }?
            .expression.as(StringLiteralExprSyntax.self)?
            .representedLiteralValue
    }
}

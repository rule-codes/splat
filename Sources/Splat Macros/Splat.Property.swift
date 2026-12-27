import Product_Macro
import SwiftSyntax

extension Splat {
    @Memberwise
    struct Property {
        let name: String
        let type: TypeSyntax
        let doc: String?
        @Default([]) let ancestry: [String]
        @Default(nil) let defaultValue: InitializerClauseSyntax?
    }
}

extension Splat.Property {
    static func all(
        of target: StructDeclSyntax,
        in declaration: some DeclGroupSyntax,
        ancestry: [String] = [],
        parents: [String] = []
    ) -> [Self] {
        let parameters = target.initializers.first?.signature.parameterClause.parameters
        if let parameters, parameters.isEmpty { return [] }

        var defaults: [String: InitializerClauseSyntax] = [:]
        for parameter in parameters ?? [] {
            defaults[parameter.firstName.unquoted] = parameter.defaultValue
        }

        return target.storedVariables.flatMap { variable in
            let doc = Splat.Documentation.text(variable.leadingTrivia)
            return variable.bindings.flatMap { binding -> [Self] in
                guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier,
                    let type = binding.typeAnnotation?.type
                else { return [] }
                let name = identifier.unquoted

                if let parent = parent(of: type), !parents.contains(parent),
                    let nested = declaration.nested(named: parent)?.nested(named: "Arguments")
                {
                    return all(
                        of: nested,
                        in: declaration,
                        ancestry: ancestry + [name],
                        parents: parents + [parent]
                    )
                }
                return [Self(name: name, type: type, doc: doc, ancestry: ancestry, defaultValue: defaults[name])]
            }
        }
    }

    private static func parent(of type: TypeSyntax) -> String? {
        guard let member = type.as(MemberTypeSyntax.self), member.name.text == "Arguments" else { return nil }
        return member.baseType.trimmedDescription.filter { $0 != "`" }
    }
}

extension Splat.Property {
    var parameter: String {
        "`\(name)`: \(type.trimmed)\(defaultValue.map { " \($0.trimmed)" } ?? "")"
    }

    static func label(_ name: String) -> String {
        let isPlain =
            name.first.map { $0 == "_" || $0.isLetter } == true
            && name.allSatisfy { $0 == "_" || $0.isLetter || $0.isNumber }
        return isPlain ? name : "`\(name)`"
    }

    static func arguments(_ values: [(path: ArraySlice<String>, name: String)]) -> String {
        var groups: [String] = []
        var rest = values[...]
        while let key = rest.first.map(\.path.first) {
            let group = rest.prefix { $0.path.first == key }
            rest = rest.dropFirst(group.count)
            if let key {
                let nested = arguments(group.map { ($0.path.dropFirst(), $0.name) })
                groups.append("\(label(key)): .init(\(nested))")
            } else {
                groups.append(group.map { "\(label($0.name)): `\($0.name)`" }.joined(separator: ", "))
            }
        }
        return groups.joined(separator: ",\n        ")
    }
}

import SwiftSyntax

extension DeclGroupSyntax {
    var initializers: [InitializerDeclSyntax] {
        memberBlock.members.compactMap { $0.decl.as(InitializerDeclSyntax.self) }
    }

    var storedVariables: [VariableDeclSyntax] {
        memberBlock.members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { $0.bindings.first?.accessorBlock == nil }
    }

    func nested(named name: String) -> StructDeclSyntax? {
        memberBlock.members.lazy
            .compactMap { $0.decl.as(StructDeclSyntax.self) }
            .first { $0.name.unquoted == name }
    }
}

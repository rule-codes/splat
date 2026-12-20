import SwiftSyntax

extension Splat {
    struct Property {
        let name: String
        let type: TypeSyntax
        let doc: String?
        let ancestry: [String]
        let defaultValue: InitializerClauseSyntax?

        init(
            name: String,
            type: TypeSyntax,
            doc: String?,
            ancestry: [String] = [],
            defaultValue: InitializerClauseSyntax? = nil
        ) {
            self.name = name
            self.type = type
            self.doc = doc
            self.ancestry = ancestry
            self.defaultValue = defaultValue
        }
    }
}

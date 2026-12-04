import SwiftSyntax

extension Splat {
    /// A stored property of the target struct, at `path` below it when it comes from a nested `Arguments`.
    struct Property {
        let name: String
        let type: TypeSyntax
        let doc: String?
        let path: [String]
        let defaultValue: InitializerClauseSyntax?

        init(
            name: String,
            type: TypeSyntax,
            doc: String?,
            path: [String] = [],
            defaultValue: InitializerClauseSyntax? = nil
        ) {
            self.name = name
            self.type = type
            self.doc = doc
            self.path = path
            self.defaultValue = defaultValue
        }
    }
}

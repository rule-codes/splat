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

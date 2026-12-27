import SwiftSyntax

extension InitializerDeclSyntax {
    var throwsClause: ThrowsClauseSyntax? { signature.effectSpecifiers?.throwsClause }
}

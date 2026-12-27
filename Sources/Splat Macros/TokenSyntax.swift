import SwiftSyntax

extension TokenSyntax {
    var unquoted: String { text.filter { $0 != "`" } }
}

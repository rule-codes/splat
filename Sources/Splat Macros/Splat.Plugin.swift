import SwiftCompilerPlugin
import SwiftSyntaxMacros

extension Splat {
    @main
    struct Plugin: CompilerPlugin {
        let providingMacros: [Macro.Type] = [
            Splat.self
        ]
    }
}

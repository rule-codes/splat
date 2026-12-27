import SwiftSyntax

extension Splat {
    enum Cases {}
}

extension Splat.Cases {
    static func generate(properties: [Splat.Property], structName: String) -> [String] {
        guard properties.allSatisfy({ $0.ancestry.isEmpty && isBoolOptional($0.type) }) else { return [] }

        return [
            """
            public static let allCases: [\(structName)] = {
                let _v: [Bool?] = [true, false, nil]
                return \(chain(properties: properties, structName: structName))
            }()
            """
        ]
    }

    private static func isBoolOptional(_ type: TypeSyntax) -> Bool {
        ["Bool?", "Optional<Bool>"].contains(type.trimmedDescription)
    }

    private static func chain(properties: [Splat.Property], structName: String) -> String {
        let arguments = properties.enumerated()
            .map { "\(Splat.Property.label($1.name)): v\($0)" }
            .joined(separator: ", ")
        return properties.indices.reversed().reduce(["\(structName)(\(arguments))"]) { lines, index in
            let operation = index == properties.indices.last ? "map" : "flatMap"
            return ["_v.\(operation) { v\(index) in"] + lines.map { "    \($0)" } + ["}"]
        }.joined(separator: "\n")
    }
}

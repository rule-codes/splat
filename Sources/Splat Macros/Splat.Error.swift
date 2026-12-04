extension Splat {
    enum Error: Swift::Error {
        case noTargetStruct(String)
        case noProperties
    }
}

extension Splat.Error: CustomStringConvertible {
    var description: String {
        switch self {
        case .noTargetStruct(let name):
            "@Splat requires a nested struct named '\(name)'"

        case .noProperties:
            "Target struct has no stored properties to splat"
        }
    }
}

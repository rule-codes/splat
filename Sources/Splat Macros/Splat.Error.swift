extension Splat {
    enum Error: Swift::Error {
        case noTargetStruct(String)
    }
}

extension Splat.Error: CustomStringConvertible {
    var description: String {
        switch self {
        case .noTargetStruct(let name):
            "@Splat requires a nested struct named '\(name)'"
        }
    }
}

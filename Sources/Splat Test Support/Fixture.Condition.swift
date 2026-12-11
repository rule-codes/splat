import Splat

extension Fixture {
    @Splat
    @frozen public struct Condition: Sendable {
        public let arguments: Arguments
        public let output: Output

        @frozen public enum Output: Sendable, Equatable {
            case valid
            case invalid
        }

        public init(_ arguments: Arguments) {
            self.arguments = arguments
            self.output = arguments.satisfied == true ? .valid : .invalid
        }

        @frozen public struct Arguments: Sendable {
            public let satisfied: Bool?

            public init(satisfied: Bool? = nil) {
                self.satisfied = satisfied
            }
        }
    }
}

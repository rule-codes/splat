import Splat

extension Fixture {
    /// A type that does not throw, and whose output is `valid` only when `satisfied` is true.
    @Splat
    public struct Condition: Sendable {
        public let arguments: Arguments
        public let output: Output

        public enum Output: Sendable, Equatable {
            case valid
            case invalid
        }

        public init(_ arguments: Arguments) {
            self.arguments = arguments
            self.output = arguments.satisfied == true ? .valid : .invalid
        }

        public struct Arguments: Sendable {
            public let satisfied: Bool?

            public init(satisfied: Bool? = nil) {
                self.satisfied = satisfied
            }
        }
    }
}

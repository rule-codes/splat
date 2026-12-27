import SwiftSyntax

extension Splat {
    struct Documentation {
        let summary: String?
        let parameters: [String: String]
    }
}

extension Splat.Documentation {
    init(_ trivia: Trivia) {
        let lines = Self.lines(trivia)
        let summary = lines.prefix { !$0.hasPrefix("- Parameters:") }

        var parameters: [String: [String]] = [:]
        var current: String?
        for line in lines.dropFirst(summary.count).dropFirst() {
            if line.hasPrefix("- ") {
                let parts = line.dropFirst(2).split(separator: ":", maxSplits: 1)
                if let name = parts.first, let text = parts.dropFirst().first {
                    let name = Self.trimmed(name)
                    current = name
                    parameters[name] = [Self.trimmed(text)]
                }
            } else if let current {
                parameters[current]?.append(line)
            }
        }

        self.init(
            summary: summary.isEmpty ? nil : summary.joined(separator: "\n/// "),
            parameters: parameters.mapValues { $0.joined(separator: "\n///     ") }
        )
    }

    static func text(_ trivia: Trivia) -> String? {
        let lines = lines(trivia)
        return lines.isEmpty ? nil : lines.joined(separator: "\n///     ")
    }

    static func thrown(_ trivia: Trivia) -> String? {
        lines(trivia)
            .first { $0.hasPrefix("- Throws:") }
            .map { trimmed($0.dropFirst("- Throws:".count)) }
    }

    private static func lines(_ trivia: Trivia) -> [String] {
        trivia.flatMap { piece -> [String] in
            switch piece {
            case .docLineComment(let text):
                [trimmed(text.dropFirst(3))]

            case .docBlockComment(let text):
                trimmed(text.dropFirst(3).dropLast(2))
                    .split(whereSeparator: \.isNewline)
                    .map { trimmed($0) }
                    .map { $0.hasPrefix("*") ? trimmed($0.dropFirst()) : $0 }

            default:
                []
            }
        }
    }

    private static func trimmed(_ text: some StringProtocol) -> String {
        String(text.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
    }
}

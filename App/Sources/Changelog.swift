import Foundation

struct ChangelogRelease: Identifiable {
    struct Block {
        enum Kind {
            case heading
            case paragraph
            case bullet(indented: Bool)
        }

        let kind: Kind
        let text: String
    }

    let version: String
    let date: String?
    let blocks: [Block]

    var id: String { version }

    static func parse(_ markdown: String) -> [Self] {
        var releases: [Self] = []
        var seenVersions: Set<String> = []
        var header: (version: String, date: String?)?
        var lines: [Substring] = []

        func finishRelease() {
            guard let header else { return }
            let blocks = parseBlocks(lines)
            guard !blocks.isEmpty, seenVersions.insert(header.version).inserted else { return }
            releases.append(Self(version: header.version, date: header.date, blocks: blocks))
        }

        for line in markdown.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let heading = line.trimmingCharacters(in: .whitespaces)
            if heading.hasPrefix("## ") {
                finishRelease()
                header = parseHeader(String(heading.dropFirst(3)))
                lines.removeAll(keepingCapacity: true)
            } else if header != nil {
                lines.append(line)
            }
        }
        finishRelease()
        return releases.sorted(by: isNewer)
    }

    private static func parseHeader(_ heading: String) -> (version: String, date: String?)? {
        let pattern = #"^\[?v?(\d+\.\d+\.\d+(?:-[\w.-]+)?(?:\+[\w.-]+)?)\]?(?:\([^)]*\))?\s*(?:[—–-]\s*)?(.*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: heading, range: NSRange(heading.startIndex..<heading.endIndex, in: heading)),
              let version = Range(match.range(at: 1), in: heading),
              let suffix = Range(match.range(at: 2), in: heading) else { return nil }
        let date = heading[suffix].trimmingCharacters(in: .whitespaces)
        return (String(heading[version]), date.isEmpty ? nil : date)
    }

    private static func isNewer(_ lhs: Self, _ rhs: Self) -> Bool {
        let lhsBase = lhs.version.prefix { $0 != "-" && $0 != "+" }
        let rhsBase = rhs.version.prefix { $0 != "-" && $0 != "+" }
        let baseOrder = String(lhsBase).compare(String(rhsBase), options: .numeric)
        if baseOrder != .orderedSame { return baseOrder == .orderedDescending }

        let lhsPrerelease = lhs.version.dropFirst(lhsBase.count).hasPrefix("-")
        let rhsPrerelease = rhs.version.dropFirst(rhsBase.count).hasPrefix("-")
        if lhsPrerelease != rhsPrerelease { return rhsPrerelease }
        return lhs.version.compare(rhs.version, options: .numeric) == .orderedDescending
    }

    private static func parseBlocks(_ lines: [Substring]) -> [Block] {
        var blocks: [Block] = []
        var kind: Block.Kind = .paragraph
        var text: [String] = []

        func finishBlock() {
            guard !text.isEmpty else { return }
            blocks.append(Block(kind: kind, text: text.joined(separator: " ")))
            text.removeAll(keepingCapacity: true)
            kind = .paragraph
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                finishBlock()
            } else if trimmed.hasPrefix("### ") {
                finishBlock()
                blocks.append(Block(kind: .heading, text: String(trimmed.dropFirst(4))))
            } else if ["- ", "* ", "+ "].contains(where: { trimmed.hasPrefix($0) }) {
                finishBlock()
                let indentation = line.prefix(while: \.isWhitespace)
                kind = .bullet(indented: indentation.count >= 2 || indentation.contains("\t"))
                text.append(String(trimmed.dropFirst(2)))
            } else {
                text.append(trimmed)
            }
        }
        finishBlock()
        return blocks
    }
}

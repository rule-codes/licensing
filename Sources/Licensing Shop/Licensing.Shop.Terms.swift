#if Shop
    public import IETF_RFC_3986
    public import Licensing

    extension Licensing.Shop {
        public struct Terms: Hashable, Sendable {
            public let updated: String
            public let blocks: [Block]

            public init(updated: String, blocks: [Block]) {
                self.updated = updated
                self.blocks = blocks
            }
        }
    }

    extension Licensing.Shop.Terms {
        public init?(markdown: String, site: IETF.RFC.`3986`.URI) {
            var lines = ArraySlice(markdown.split(separator: "\n", omittingEmptySubsequences: false).map(String.init))
            if lines.first == "---" {
                let end = lines.dropFirst().drop { $0 != "---" }
                if !end.isEmpty { lines = end.dropFirst() }
            }
            var updated = ""
            var blocks: [Block] = []
            for part in lines.split(whereSeparator: { $0.allSatisfy(\.isWhitespace) }) {
                var paragraph: [String] = []
                for line in part {
                    if line.hasPrefix("<p class=\"meta\">") {
                        let written = line.split(separator: "updated ", maxSplits: 1, omittingEmptySubsequences: false).dropFirst().first ?? ""
                        updated = String(written.prefix { $0 != "<" }.reversed().drop(while: \.isWhitespace).reversed())
                    } else if line.hasPrefix("## ") {
                        if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: " "))) }
                        paragraph = []
                        blocks.append(.heading(Self.absolute(String(line.dropFirst(3)), site: site)))
                    } else if !line.hasPrefix("# ") {
                        paragraph.append(Self.absolute(line, site: site))
                    }
                }
                if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: " "))) }
            }
            guard !updated.isEmpty else { return nil }
            self.init(updated: updated, blocks: blocks)
        }

        static func absolute(_ line: String, site: IETF.RFC.`3986`.URI) -> String {
            let written = "\(site)"
            let root = written.hasSuffix("/") ? String(written.dropLast()) : written
            return [Segment](markdown: line).map { $0.markdown(at: root) }.joined()
                .split(separator: "**", omittingEmptySubsequences: false).joined()
                .filter { $0 != "`" }
        }

        public var text: String { blocks.map(\.text).joined(separator: "\n\n") }
    }
#endif

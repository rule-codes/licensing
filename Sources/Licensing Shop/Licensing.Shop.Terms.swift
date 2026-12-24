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
            var lines = markdown.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            if lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") {
                lines.removeSubrange(0...end)
            }
            var updated = ""
            var blocks: [Block] = []
            for part in lines.split(whereSeparator: { $0.allSatisfy(\.isWhitespace) }) {
                var paragraph: [String] = []
                for line in part {
                    if line.hasPrefix("<p class=\"meta\">") {
                        updated = line.firstMatch(of: /updated ([^<]*[^<\s])/).map { String($0.output.1) } ?? ""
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

        static var link: Regex<(Substring, Substring, Substring)> { /\[([^\]]+)\]\(([^)]+)\)/ }

        static func absolute(_ line: String, site: IETF.RFC.`3986`.URI) -> String {
            let written = "\(site)"
            let root = written.hasSuffix("/") ? String(written.dropLast()) : written
            return line.replacing(link) { match in
                "[\(match.output.1)](\(match.output.2.hasPrefix("/") ? root : "")\(match.output.2))"
            }
            .replacing("**", with: "")
            .replacing("`", with: "")
        }

        public var text: String { blocks.map(\.text).joined(separator: "\n\n") }
    }
#endif

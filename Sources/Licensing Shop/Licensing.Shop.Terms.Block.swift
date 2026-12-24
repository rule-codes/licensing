#if Shop
    public import Licensing

    extension Licensing.Shop.Terms {
        public enum Block: Hashable, Sendable {
            case heading(String)
            case paragraph(String)
        }
    }

    extension Licensing.Shop.Terms.Block {
        var markdown: String {
            switch self {
            case .heading(let markdown), .paragraph(let markdown): markdown
            }
        }

        var segments: [Licensing.Shop.Terms.Segment] {
            var segments: [Licensing.Shop.Terms.Segment] = []
            var rest = Substring(markdown)
            while let match = rest.firstMatch(of: Licensing.Shop.Terms.link) {
                let before = rest[..<match.range.lowerBound]
                if !before.isEmpty { segments.append(.text(String(before))) }
                segments.append(.link(text: String(match.output.1), address: String(match.output.2)))
                rest = rest[match.range.upperBound...]
            }
            if !rest.isEmpty { segments.append(.text(String(rest))) }
            return segments
        }

        var text: String { segments.map(\.plain).joined() }
    }
#endif

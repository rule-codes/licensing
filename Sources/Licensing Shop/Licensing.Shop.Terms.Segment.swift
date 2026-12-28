#if Shop
    import Licensing

    extension Licensing.Shop.Terms {
        enum Segment: Hashable, Sendable {
            case text(String)
            case link(text: String, address: String)
        }
    }

    extension Licensing.Shop.Terms.Segment {
        var plain: String {
            switch self {
            case .text(let text): return text

            case .link(let text, let address):
                let shown = address.hasPrefix("mailto:") ? String(address.dropFirst("mailto:".count)) : address
                return shown == text ? text : "\(text) (\(shown))"
            }
        }

        func markdown(at root: String) -> String {
            switch self {
            case .text(let text): text
            case .link(let text, let address): "[\(text)](\(address.hasPrefix("/") ? root : "")\(address))"
            }
        }

        private static func link(opening rest: inout Substring) -> Self? {
            let text = rest.prefix { $0 != "]" }
            let after = rest.drop { $0 != "]" }
            guard !text.isEmpty, after.hasPrefix("](") else { return nil }
            let target = after.dropFirst(2)
            let address = target.prefix { $0 != ")" }
            let end = target.drop { $0 != ")" }
            guard !address.isEmpty, !end.isEmpty else { return nil }
            rest = end.dropFirst()
            return .link(text: String(text), address: String(address))
        }

        fileprivate static func all(in markdown: String) -> [Self] {
            var segments: [Self] = []
            var text = ""
            var rest = Substring(markdown)
            while let character = rest.popFirst() {
                guard character == "[", let link = link(opening: &rest) else {
                    text.append(character)
                    continue
                }
                if !text.isEmpty { segments.append(.text(text)) }
                text = ""
                segments.append(link)
            }
            if !text.isEmpty { segments.append(.text(text)) }
            return segments
        }
    }

    extension [Licensing.Shop.Terms.Segment] {
        init(markdown: String) { self = Element.all(in: markdown) }
    }
#endif

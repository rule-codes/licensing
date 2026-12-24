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
    }
#endif

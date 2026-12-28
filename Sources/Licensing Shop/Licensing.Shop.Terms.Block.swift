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

        var segments: [Licensing.Shop.Terms.Segment] { .init(markdown: markdown) }

        var text: String { segments.map(\.plain).joined() }
    }
#endif

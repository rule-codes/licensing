#if Shop
    public import HTML
    public import Licensing

    extension Licensing.Shop.Terms {
        public struct View: Hashable, Sendable {
            public let terms: Licensing.Shop.Terms

            public init(terms: Licensing.Shop.Terms) {
                self.terms = terms
            }
        }
    }

    extension Licensing.Shop.Terms.View: HTML.View {
        public var body: some HTML.View {
            HTML.ForEach(terms.blocks, id: \.self) { block in
                switch block {
                case .heading:
                    HTML.h3 { Self.inline(block) }
                        .styled([
                            "margin": "20px 0 6px", "font-size": "14px", "font-weight": "600", "color": Licensing.Shop.Letter.View.ink,
                        ])

                case .paragraph:
                    HTML.p { Self.inline(block) }
                        .styled([
                            "margin": "0 0 10px", "font-size": "13px", "line-height": "1.5", "color": Licensing.Shop.Letter.View.muted,
                        ])
                }
            }
        }

        static func inline(_ block: Licensing.Shop.Terms.Block) -> some HTML.View {
            HTML.ForEach(block.segments, id: \.self) { segment in
                switch segment {
                case .text(let text): text
                case .link(let text, let address): Licensing.Shop.Letter.View.link(address, text)
                }
            }
        }
    }
#endif

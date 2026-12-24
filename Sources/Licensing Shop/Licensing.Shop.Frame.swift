#if Shop
    public import Licensing

    extension Licensing.Shop {
        public struct Frame: Hashable, Sendable {
            public let stylesheet: String
            public let links: [Link]
            public let imprint: String

            public init(stylesheet: String, links: [Link], imprint: String) {
                self.stylesheet = stylesheet
                self.links = links
                self.imprint = imprint
            }
        }
    }
#endif

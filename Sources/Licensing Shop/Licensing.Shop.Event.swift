#if Shop
    public import Licensing

    extension Licensing.Shop {
        public enum Event: Sendable, Hashable {
            case bought(Purchase)
            case returned(Licensing.Mode)
            case other(Licensing.Mode)
        }
    }

    extension Licensing.Shop.Event {
        public var mode: Licensing.Mode {
            switch self {
            case .bought(let purchase): purchase.mode
            case .returned(let mode), .other(let mode): mode
            }
        }
    }
#endif

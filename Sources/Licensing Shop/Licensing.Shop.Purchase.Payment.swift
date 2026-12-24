#if Shop
    public import Licensing

    extension Licensing.Shop.Purchase {
        public enum Payment: Sendable, Hashable {
            case paid
            case waiting
            case lapsed
        }
    }
#endif

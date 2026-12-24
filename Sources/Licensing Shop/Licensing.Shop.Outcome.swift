#if Shop
    public import Licensing

    extension Licensing.Shop {
        public enum Outcome: Hashable, Sendable {
            case sent
            case duplicate
            case ignored
            case revoked
            case refused
        }
    }
#endif

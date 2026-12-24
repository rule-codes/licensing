#if Shop
    public import Licensing

    extension Licensing.Shop.Reissued {
        public enum Letters: Hashable, Sendable {
            case sent
            case counted
        }
    }
#endif

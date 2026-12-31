extension Licensing.Keys {
    public enum Unavailable: Swift.Error, Equatable, Hashable {
        case unreadable
        case unwritable
    }
}

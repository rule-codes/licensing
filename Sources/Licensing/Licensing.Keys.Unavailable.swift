extension Licensing.Keys {
    public enum Unavailable: Swift.Error, Equatable, Hashable, Sendable {
        case unreadable
        case unwritable
    }
}

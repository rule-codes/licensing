extension Licensing.Client {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case refused(Swift.Int)
        case unreachable
        case unreadable
    }
}

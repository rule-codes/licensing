public import ISO_8601

extension Licensing {
    public enum Failure: Swift.Error, Equatable, Hashable, Sendable {
        case malformed
        case forged
        case otherProduct(String)
        case expired(updatesUntil: ISO.`8601`.CalendarDate)
        case revoked
    }
}

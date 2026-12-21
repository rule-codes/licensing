public import Interface
public import Time

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Keys: Keys.Interface, Sendable {
        public protocol Interface {
            func callAsFunction() async throws(Licensing.Keys.Unavailable) -> Swift.String?
            func store(_ key: Swift.String?) async throws(Licensing.Keys.Unavailable)
            func trial(_ now: Time.Instant) async -> Time.Instant
            func activated() async
        }
    }
}

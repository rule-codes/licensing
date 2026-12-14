extension Licensing {
    public struct Scheme: Hashable, Sendable {
        public let rawValue: String
    }
}

extension Licensing.Scheme {
    public init(_ product: String, _ compiled: Licensing.Configuration.Build) {
        self.init(rawValue: compiled == .release ? product : product + "-dev")
    }

    public init(_ configuration: Licensing.Configuration) {
        self.init(configuration.product, configuration.compiled)
    }
}

extension String {
    public init(_ scheme: Licensing.Scheme) {
        self = scheme.rawValue
    }
}

public import Package

extension Licensing {
    public struct Scheme: Hashable, Sendable {
        public let rawValue: String
    }
}

extension Licensing.Scheme {
    public init(_ product: Package.Product.Name, _ compiled: Licensing.Configuration.Build) {
        self.init(rawValue: compiled == .release ? product.underlying : product.underlying + "-dev")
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

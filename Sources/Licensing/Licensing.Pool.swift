public import Cardinal

extension Licensing {
    public struct Pool: Swift.Sendable, Swift.Equatable {
        public let percent: Cardinal
        public let packages: [Package]
        public let years: Cardinal

        public init(percent: Cardinal, packages: [Package], years: Cardinal = 1) {
            self.years = years
            self.percent = percent
            self.packages = packages
        }
    }
}

extension Licensing.Pool {
    public static func parts(of received: Cardinal, over dependencies: [Swift.String], in pool: Self) throws(Cardinal.Error) -> [Part] {
        let names = Swift.Set(dependencies).sorted()
        let total = try Licensing.portion(of: received, pool.percent, over: 100).share
        guard total > .zero, !names.isEmpty else { return [] }
        let known = pool.packages.reduce(into: [Swift.String: Package]()) { $0[$1.name] = $1 }
        let packages = names.map { known[$0] ?? Package(name: $0, creators: []) }
        let shares = try divide(total, by: packages.map(\.weight))
        var parts: [Part] = []
        for (package, share) in zip(packages, shares) where share > .zero {
            if package.creators.isEmpty {
                parts.append(Part(package: package.name, creator: nil, amount: share))
            } else {
                let creators = package.creators.sorted()
                for (creator, amount) in try zip(creators, divide(share, by: creators.map { _ in .one })) where amount > .zero {
                    parts.append(Part(package: package.name, creator: creator, amount: amount))
                }
            }
        }
        return parts
    }

    static func divide(_ amount: Cardinal, by weights: [Cardinal]) throws(Cardinal.Error) -> [Cardinal] {
        let sum = try Licensing.sum(weights)
        guard sum > .zero else { return weights }
        var shares = try weights.map { weight throws(Cardinal.Error) in try Licensing.portion(of: amount, weight, over: sum).share }
        let rests = try weights.map { weight throws(Cardinal.Error) in try Licensing.portion(of: amount, weight, over: sum).rest }
        let left = amount.subtract.saturating(try Licensing.sum(shares))
        let order = weights.indices.sorted { (rests[$0], $1) > (rests[$1], $0) }
        for index in order.prefix(left) { shares[index] = shares[index].add.saturating(.one) }
        return shares
    }
}

extension Licensing.Pool {
    public static func statement(for creator: Licensing.Creator, of payments: [(received: Cardinal, dependencies: [Swift.String])], in pool: Self) throws(Cardinal.Error) -> [Part] {
        var statement: [Part] = []
        for payment in payments {
            statement += try parts(of: payment.received, over: payment.dependencies, in: pool).lazy.filter { $0.creator == creator }
        }
        return statement
    }
}

extension Licensing.Pool.Package {
    public static let light = Cardinal.one
}

extension Licensing.Pool {
    package static let year: Swift.Int64 = 365 * 86_400

    public var span: Swift.Int {
        Swift.Int(clamping: years)
    }
}

extension Licensing.Pool: Swift.Hashable {}

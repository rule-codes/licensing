public import Cardinal

extension Licensing {
    public struct Pool: Swift.Sendable, Swift.Equatable {
        public let percent: Swift.Int
        public let packages: [Package]
        public let years: Cardinal

        public init(percent: Swift.Int, packages: [Package], years: Cardinal = 1) {
            self.years = years
            self.percent = percent
            self.packages = packages
        }
    }
}

extension Licensing.Pool {
    public struct Package: Swift.Sendable, Swift.Equatable {
        public let name: Swift.String
        public let weight: Swift.Int
        public let creators: [Swift.String]

        public init(name: Swift.String, weight: Swift.Int = Self.light, creators: [Swift.String]) {
            self.name = name
            self.weight = weight
            self.creators = creators
        }
    }

    public struct Part: Swift.Sendable, Swift.Equatable {
        public let package: Swift.String
        public let creator: Swift.String?
        public let amount: Swift.Int

        public init(package: Swift.String, creator: Swift.String?, amount: Swift.Int) {
            self.package = package
            self.creator = creator
            self.amount = amount
        }
    }

    public static func parts(of received: Swift.Int, over dependencies: [Swift.String], in pool: Self) -> [Part] {
        let names = Swift.Set(dependencies).sorted()
        let total = received > 0 ? received * pool.percent / 100 : 0
        guard total > 0, !names.isEmpty else { return [] }
        let known = pool.packages.reduce(into: [Swift.String: Package]()) { $0[$1.name] = $1 }
        let packages = names.map { known[$0] ?? Package(name: $0, creators: []) }
        let shares = divide(total, by: packages.map(\.weight))
        var parts: [Part] = []
        for (package, share) in zip(packages, shares) where share > 0 {
            if package.creators.isEmpty {
                parts.append(Part(package: package.name, creator: nil, amount: share))
            } else {
                let creators = package.creators.sorted()
                for (creator, amount) in zip(creators, divide(share, by: creators.map { _ in 1 })) where amount > 0 {
                    parts.append(Part(package: package.name, creator: creator, amount: amount))
                }
            }
        }
        return parts
    }

    static func divide(_ amount: Swift.Int, by weights: [Swift.Int]) -> [Swift.Int] {
        let sum = weights.reduce(0, +)
        guard sum > 0 else { return weights.map { _ in 0 } }
        var shares = weights.map { amount * $0 / sum }
        let left = amount - shares.reduce(0, +)
        let order = weights.indices.sorted { (amount * weights[$0] % sum, $1) > (amount * weights[$1] % sum, $0) }
        for index in order.prefix(left) { shares[index] += 1 }
        return shares
    }
}

extension Licensing.Pool {
    public static func statement(for creator: Swift.String, of payments: [(received: Swift.Int, dependencies: [Swift.String])], in pool: Self) -> [Part] {
        payments.flatMap { parts(of: $0.received, over: $0.dependencies, in: pool) }.filter { $0.creator == creator }
    }
}

extension Licensing.Pool.Package {
    public static let light = 1
}

extension Licensing.Pool {
    public var span: Swift.Int {
        do {
            return try Swift.Int(years)
        } catch {
            return Swift.Int.max
        }
    }
}

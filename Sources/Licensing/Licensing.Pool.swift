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
    public static func parts(of received: Cardinal, over dependencies: [Swift.String], in pool: Self) -> [Part] {
        let names = Swift.Set(dependencies).sorted()
        let total = Swift.Int(clamping: received) * Swift.Int(clamping: pool.percent) / 100
        guard total > 0, !names.isEmpty else { return [] }
        let known = pool.packages.reduce(into: [Swift.String: Package]()) { $0[$1.name] = $1 }
        let packages = names.map { known[$0] ?? Package(name: $0, creators: []) }
        let shares = divide(total, by: packages.map { Swift.Int(clamping: $0.weight) })
        var parts: [Part] = []
        for (package, share) in zip(packages, shares) where share > 0 {
            if package.creators.isEmpty {
                parts.append(Part(package: package.name, creator: nil, amount: Cardinal(UInt(share))))
            } else {
                let creators = package.creators.sorted()
                for (creator, amount) in zip(creators, divide(share, by: creators.map { _ in 1 })) where amount > 0 {
                    parts.append(Part(package: package.name, creator: creator, amount: Cardinal(UInt(amount))))
                }
            }
        }
        return parts
    }

    static func divide(_ amount: Swift.Int, by weights: [Swift.Int]) -> [Swift.Int] {
        let sum = weights.reduce(0, +)
        guard sum > 0 else { return [Swift.Int](repeating: 0, count: weights.count) }
        var shares = weights.map { amount * $0 / sum }
        let left = amount - shares.reduce(0, +)
        let order = weights.indices.sorted { (amount * weights[$0] % sum, $1) > (amount * weights[$1] % sum, $0) }
        for index in order.prefix(left) { shares[index] += 1 }
        return shares
    }
}

extension Licensing.Pool {
    public static func statement(for creator: Licensing.Creator, of payments: [(received: Cardinal, dependencies: [Swift.String])], in pool: Self) -> [Part] {
        payments.flatMap { parts(of: $0.received, over: $0.dependencies, in: pool) }.filter { $0.creator == creator }
    }
}

extension Licensing.Pool.Package {
    public static let light = Cardinal.one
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

extension Licensing.Pool: Swift.Hashable {}

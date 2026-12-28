import Cardinal
import Licensing
import Testing

@Suite struct `Licensing.Pool Tests` {
    static let ada = Licensing.Creator(rawValue: "ada")
    static let grace = Licensing.Creator(rawValue: "grace")
    static let shared = Licensing.Pool(percent: 75, packages: [.init(name: "html", creators: [ada, grace])])
    static let names = ["css", "html", "json", "sql"]

    static func divide(_ amount: Int, by weights: [Int]) -> [Int] {
        let sum = weights.reduce(0, +)
        guard sum > 0 else { return weights }
        var shares = weights.map { amount * $0 / sum }
        let left = amount - shares.reduce(0, +)
        let order = weights.indices.sorted { (amount * weights[$0] % sum, $1) > (amount * weights[$1] % sum, $0) }
        for index in order.prefix(left) { shares[index] += 1 }
        return shares
    }

    @Test func `the pool is divided as before`() throws {
        var numbers = Numbers(state: 11)
        for amount in amounts(1_000_000_000_000) {
            let weights = Self.names.map { _ in Int.random(in: 0...12, using: &numbers) }
            let percent = Int.random(in: 0...100, using: &numbers)
            let packages = zip(Self.names, weights).map { Licensing.Pool.Package(name: $0, weight: Cardinal(UInt($1)), creators: [Self.ada]) }
            let parts = try Licensing.Pool.parts(of: Cardinal(UInt(amount)), over: Self.names, in: .init(percent: Cardinal(UInt(percent)), packages: packages))
            let former = zip(Self.names, Self.divide(amount * percent / 100, by: weights)).filter { $0.1 > 0 }
            #expect(parts.map(\.package) == former.map(\.0))
            #expect(parts.map(\.amount) == former.map { Cardinal(UInt($0.1)) })
        }
    }

    @Test func `creators share by name, in whatever order a package lists them`() throws {
        let pool = Licensing.Pool(percent: 100, packages: [.init(name: "html", creators: [Self.grace, Self.ada])])
        let parts = try Licensing.Pool.parts(of: 5, over: ["html"], in: pool)
        #expect(parts.map(\.creator) == [Self.ada, Self.grace])
        #expect(parts.map(\.amount) == [3, 2])
    }

    @Test func `the largest amount is divided without losing a unit`() throws {
        let most = Cardinal.max
        let parts = try Licensing.Pool.parts(of: most, over: ["html", "json"], in: .init(percent: 100, packages: [.init(name: "html", weight: 10, creators: [Self.ada, Self.grace])]))
        #expect(parts.map(\.creator) == [Self.ada, Self.grace, nil])
        #expect(try parts.map(\.amount).reduce(Cardinal.zero) { try $0.add.exact($1) } == most)
        #expect(parts[2].amount == Cardinal(UInt.max / 11))
        #expect(try Licensing.Pool.parts(of: most, over: ["html"], in: Self.shared).map(\.amount) == [6_917_529_027_641_081_856, 6_917_529_027_641_081_855])
    }

    @Test func `more than the largest amount to divide, and weights that add up to more, are refused`() {
        let heavy = Licensing.Pool(percent: 100, packages: [.init(name: "html", weight: .max, creators: [])])
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.parts(of: .max, over: ["html"], in: .init(percent: 101, packages: [])) }
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.parts(of: 100, over: ["html", "json"], in: heavy) }
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.statement(for: Self.ada, of: [(.max, ["html"])], in: .init(percent: 101, packages: [])) }
    }

    @Test func `packages without weight take nothing`() throws {
        let weightless = Licensing.Pool(percent: 100, packages: [.init(name: "html", weight: 0, creators: [])])
        #expect(try Licensing.Pool.parts(of: 100, over: ["html"], in: weightless).isEmpty)
    }
}

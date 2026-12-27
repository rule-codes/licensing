import Cardinal
import ISO_4217
import Licensing
import Testing
import Time

/// The formulas in `Int` that the sums of money and the days were counted with, for the values they could hold.
@Suite struct `Former Arithmetic Tests` {
    struct Sequence: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return state ^ (state >> 29)
        }
    }

    static let creator = Licensing.Creator(rawValue: "ada")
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

    static func amounts(_ most: Int) -> [Int] {
        var numbers = Sequence(state: 7)
        return [0, 1, 2, 99, 100, 101, most - 1, most] + (0..<200).map { _ in Int.random(in: 0...most, using: &numbers) }
    }

    @Test func `the pool is divided as before`() throws {
        var numbers = Sequence(state: 11)
        for amount in Self.amounts(1_000_000_000_000) {
            let weights = Self.names.map { _ in Int.random(in: 0...12, using: &numbers) }
            let percent = Int.random(in: 0...100, using: &numbers)
            let packages = zip(Self.names, weights).map { Licensing.Pool.Package(name: $0, weight: Cardinal(UInt($1)), creators: [Self.creator]) }
            let parts = try Licensing.Pool.parts(of: Cardinal(UInt(amount)), over: Self.names, in: .init(percent: Cardinal(UInt(percent)), packages: packages))
            let former = zip(Self.names, Self.divide(amount * percent / 100, by: weights)).filter { $0.1 > 0 }
            #expect(parts.map(\.package) == former.map(\.0))
            #expect(parts.map(\.amount) == former.map { Cardinal(UInt($0.1)) })
        }
    }

    @Test func `a refund returns the tax it returned before`() throws {
        var numbers = Sequence(state: 13)
        let moment = Time.Instant(secondsSinceUnixEpoch: 0)
        for amount in Self.amounts(1_000_000_000) where amount > 0 {
            let tax = Int.random(in: 0...amount, using: &numbers)
            let total = Int.random(in: 1...amount, using: &numbers)
            let receipt = Licensing.Receipt(id: "in_1", payment: nil, subscription: nil, amount: Cardinal(UInt(amount)), tax: Cardinal(UInt(tax)), currency: .eur, moment: moment, test: true)
            #expect(try receipt.refund(returning: Cardinal(UInt(total)), after: [], at: moment)?.tax == Cardinal(UInt(tax * total / amount)))
        }
    }

    @Test func `a sale over several years is spread as before`() throws {
        for amount in Self.amounts(.max) {
            let receipt = Licensing.Receipt(id: "in_1", payment: "cs_1", subscription: nil, amount: Cardinal(UInt(amount)), tax: 0, currency: .eur, moment: Time.Instant(secondsSinceUnixEpoch: 0), test: true)
            let part = amount / 7
            #expect(try receipt.entries(in: .init(percent: 50, packages: [], years: 7)).map(\.net) == [Cardinal(UInt(amount - part * 6))] + [Cardinal](repeating: Cardinal(UInt(part)), count: 6))
        }
    }

    @Test func `the days are counted as before`() {
        for amount in Self.amounts(Int(Int32.max)) {
            for seconds in [Int64(amount), -Int64(amount)] {
                let day = seconds >= 0 ? seconds / 86_400 : (seconds - 86_399) / 86_400
                #expect(Licensing.Trial.day(Time.Instant(secondsSinceUnixEpoch: seconds), offset: 0) == day)
            }
        }
    }
}

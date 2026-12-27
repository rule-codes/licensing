struct Numbers: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 29)
    }
}

func amounts(_ most: Int) -> [Int] {
    var numbers = Numbers(state: 7)
    return [0, 1, 2, 99, 100, 101, most - 1, most] + (0..<200).map { _ in Int.random(in: 0...most, using: &numbers) }
}

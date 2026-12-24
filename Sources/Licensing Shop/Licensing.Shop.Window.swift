#if Shop
    import Licensing
    import Time

    extension Licensing.Shop {
        struct Window<Key: Hashable & Sendable>: Sendable {
            let most: Int
            let span: Duration
            private var times: [Key: [Time.Instant]] = [:]

            init(most: Int, per span: Duration) {
                self.most = most
                self.span = span
            }
        }
    }

    extension Licensing.Shop.Window {
        mutating func admits(_ key: Key, at now: Time.Instant) -> Bool {
            let span = span
            times = times.compactMapValues { times in
                let kept = times.filter { now - $0 < span }
                return kept.isEmpty ? nil : kept
            }
            return times[key, default: []].count < most
        }

        mutating func count(_ key: Key, at now: Time.Instant) {
            times[key, default: []].append(now)
        }
    }
#endif

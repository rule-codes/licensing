#if Shop
    import Licensing
    import Time

    extension Licensing.Shop {
        actor Memory {
            private var claims: [String: Time.Instant] = [:]
            private var callers = Window<String>(most: 5, per: .seconds(3_600))
            private var mailed = Window<String>(most: 3, per: .seconds(86_400))
            private var recent = Window<Bool>(most: 60, per: .seconds(3_600))
            private var lookups = Window<String>(most: 30, per: .seconds(3_600))
            private var asked: [String: (moment: Time.Instant, rest: Duration)] = [:]
            private var revocations: (list: Licensing.Revocations, read: Time.Instant)?
        }
    }

    extension Licensing.Shop.Memory {
        func claim(_ purchase: String, at now: Time.Instant) -> Bool {
            claims = claims.filter { now - $0.value < .seconds(3 * 86_400) }
            guard claims[purchase] == nil else { return false }
            claims[purchase] = now
            return true
        }

        func release(_ purchase: String) {
            claims[purchase] = nil
        }
    }

    extension Licensing.Shop.Memory {
        func resends(_ address: String, from caller: String, at now: Time.Instant) -> Bool {
            asked = asked.filter { now - $0.value.moment < $0.value.rest }
            if !caller.isEmpty {
                guard callers.admits(caller, at: now) else { return false }
                callers.count(caller, at: now)
            }
            guard asked[address] == nil, mailed.admits(address, at: now), recent.admits(true, at: now) else { return false }
            asked[address] = (now, .seconds(600))
            return true
        }

        func resent(_ address: String, at now: Time.Instant) {
            mailed.count(address, at: now)
            recent.count(true, at: now)
        }

        func failed(_ address: String, at now: Time.Instant) {
            asked[address] = (now, .seconds(60))
        }
    }

    extension Licensing.Shop.Memory {
        func looks(_ caller: String, at now: Time.Instant) -> Bool {
            guard lookups.admits(caller, at: now) else { return false }
            lookups.count(caller, at: now)
            return true
        }
    }

    extension Licensing.Shop.Memory {
        func fresh(at now: Time.Instant) -> Licensing.Revocations? {
            guard let revocations, now - revocations.read < .seconds(3_600), revocations.read <= now else { return nil }
            return revocations.list
        }

        func keep(_ list: Licensing.Revocations, at now: Time.Instant) {
            revocations = (list, now)
        }

        func stale() {
            revocations = nil
        }
    }
#endif

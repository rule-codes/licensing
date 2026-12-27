public import Cardinal
public import Time

extension Licensing {
    public enum Status: Equatable, Sendable {
        case licensed(Licensing.License)
        case trial(daysLeft: Int)
        case expired(Licensing.Failure?)
    }
}

extension Licensing.Status {
    public init(
        _ configuration: Licensing.Configuration,
        key: String?,
        trialStart: Time.Instant,
        now: Time.Instant,
        revocations: Licensing.Revocations? = nil
    ) {
        let days = (Int128(now.seconds) &- Int128(trialStart.seconds)) / 86_400
        let elapsed = Int(clamping: max(0, min(days, 3_650)))
        self = Self.status(configuration, key: key, elapsed: elapsed, revocations: revocations)
    }

    public init(
        _ configuration: Licensing.Configuration,
        key: String?,
        used: Cardinal,
        revocations: Licensing.Revocations? = nil
    ) {
        self = Self.status(configuration, key: key, elapsed: Int(clamping: min(used, 3_650).subtract.saturating(.one)), revocations: revocations)
    }

    static func status(_ configuration: Licensing.Configuration, key: String?, elapsed: Int, revocations: Licensing.Revocations?) -> Self {
        var failure: Licensing.Failure?
        if let key {
            do throws(Licensing.Failure) {
                let license = try configuration.license(Licensing.Key(key))
                if revocations?.revokes(license) == true { throw .revoked }
                return .licensed(license)
            } catch {
                failure = error
            }
        }
        let days = Int(configuration.trial.components.seconds / 86_400)
        let left = days &- 1 &- elapsed
        return left >= 0 ? .trial(daysLeft: left) : .expired(failure)
    }

    public var allowed: Bool { Bool(allowing: self) }

    static func installs(_ status: Self, _ build: Licensing.Build) -> Bool {
        guard case .licensed(let license) = status else { return true }
        return license.covers(build)
    }

    public func installs(_ build: Licensing.Build) -> Bool {
        Self.installs(self, build)
    }
}

extension Bool {
    init(allowing status: Licensing.Status) {
        switch status {
        case .licensed, .trial: self = true
        case .expired: self = false
        }
    }
}

extension Licensing.Status: Swift.Hashable {}

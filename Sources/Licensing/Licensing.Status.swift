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
        var failure: Licensing.Failure?
        if let key {
            do throws(Licensing.Failure) {
                let license = try configuration.license(Licensing.Key(key))
                if revocations?.revokes(license) == true { throw .revoked }
                self = .licensed(license)
                return
            } catch {
                failure = error
            }
        }
        let seconds = now.seconds - trialStart.seconds
        let elapsed = Int(max(0, min(seconds, 3_650 * 86_400)) / 86_400)
        let days = Int(configuration.trial.components.seconds / 86_400)
        let left = days - 1 - elapsed
        self = left >= 0 ? .trial(daysLeft: left) : .expired(failure)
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

public import ISO_8601
public import Time

extension Licensing {
    public enum Updates: Hashable, Sendable {
        case until(ISO.`8601`.CalendarDate)
        case ended(ISO.`8601`.CalendarDate)
    }
}

extension Licensing.Updates {
    public init(_ license: Licensing.License, at now: Time.Instant) {
        let today: ISO.`8601`.CalendarDate
        do throws(ISO.`8601`.DateTime.Error) {
            today = try ISO.`8601`.DateTime(now).date
        } catch {
            preconditionFailure("\(now) has no four-digit year")
        }
        self = today <= license.updatesUntil ? .until(license.updatesUntil) : .ended(license.updatesUntil)
    }

    public var ended: Bool {
        guard case .ended = self else { return false }
        return true
    }
}

extension Licensing.License {
    public func updates(at now: Time.Instant) -> Licensing.Updates {
        Licensing.Updates(self, at: now)
    }
}

extension Licensing.Status {
    public func updates(at now: Time.Instant) -> Licensing.Updates? {
        guard case .licensed(let license) = self else { return nil }
        return license.updates(at: now)
    }
}

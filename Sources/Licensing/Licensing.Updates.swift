public import ISO_8601_1
public import Time

extension Licensing {
    public enum Updates: Hashable, Sendable {
        case until(ISO.`8601`.`1`.CalendarDate)
        case ended(ISO.`8601`.`1`.CalendarDate)
    }
}

extension Licensing.Updates {
    public init(_ license: Licensing.License, at now: Time.Instant) {
        let ended: Bool
        do throws(ISO.`8601`.`1`.CalendarDate.Error) {
            ended = try ISO.`8601`.`1`.CalendarDate(now, in: .identity) > license.until
        } catch {
            ended = now.seconds > 0
        }
        self = ended ? .ended(license.until) : .until(license.until)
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

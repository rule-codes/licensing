public import Licensing
public import SQL
import SQL_Macros
public import Time

extension Licensing.Payout.Schedule {
    @Table("rhythms")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let creator: Licensing.Creator
        @Column(as: Licensing.Seconds.self) public let since: Time.Instant
        public let rhythm: Swift.String

        package init(creator: Licensing.Creator, since: Time.Instant, rhythm: Swift.String) {
            self.creator = creator
            self.since = since
            self.rhythm = rhythm
        }
    }
}

extension Licensing.Payout.Schedule.Record {
    package static func of(_ creator: Licensing.Creator) -> SQL.Where<Self> {
        Self.where { $0.creator.eq(creator) }
    }

    package static func superseded(_ creator: Licensing.Creator, by change: Licensing.Payout.Schedule.Change, at moment: Time.Instant) -> SQL.Where<Self> {
        let since = change.since
        return Self.where { $0.creator.eq(creator) && ($0.since.gte(#bind(since)) || $0.since.gt(#bind(moment))) }
    }
}

extension Licensing.Payout.Schedule {
    package init(_ records: [Record]) {
        self.init(
            changes: records.compactMap { record in
                Licensing.Payout.Rhythm(rawValue: record.rhythm).map { Change(rhythm: $0, since: record.since) }
            }
        )
    }
}

extension Licensing.Payout.Schedule.Record: Swift.Hashable {}

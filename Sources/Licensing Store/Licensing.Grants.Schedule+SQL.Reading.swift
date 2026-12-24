public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Schedule: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) -> Licensing.Payout.Schedule {
        try Licensing.Payout.Schedule(Licensing.Payout.Schedule.Record.of(asked.creator).fetch.all(connection))
    }
}

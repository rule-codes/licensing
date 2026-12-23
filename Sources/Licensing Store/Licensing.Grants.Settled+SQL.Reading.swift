public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Settled: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Swift.String? {
        try Licensing.Payout.Record.of(asked.payout).fetch.one(connection)?.reference
    }
}

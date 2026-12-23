public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Lapsing: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> [Licensing.Grant] {
        try Licensing.Grant.Record.lapsing(before: asked.before)
            .order { ($0.until, $0.payment) }
            .fetch.all(connection)
            .map(Licensing.Grant.init)
    }
}

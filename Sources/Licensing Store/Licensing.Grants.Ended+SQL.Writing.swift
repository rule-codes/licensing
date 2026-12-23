public import Cardinal
public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Ended: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Cardinal {
        let running = try Licensing.Grant.Record.renewed(by: asked.subscription).fetch.all(connection).filter { $0.ended == nil }
        for row in running {
            try Licensing.Grant.Record.ending(row.payment, at: asked.moment).execute(connection)
        }
        return Cardinal(Swift.UInt(running.count))
    }
}

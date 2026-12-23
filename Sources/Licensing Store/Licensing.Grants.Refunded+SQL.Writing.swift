public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Refunded: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Swift.Bool {
        if try Licensing.Refund.Record.of(asked.refund.id).fetch.one(connection) != nil { return false }
        try Licensing.Refund.Record.insertion(Licensing.Refund.Record(asked.refund)).execute(connection)
        return true
    }
}

public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Record: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Licensing.Grant {
        if let held = try Licensing.Grant.Record.of(asked.grant.payment).fetch.one(connection) { return Licensing.Grant(held) }
        try Licensing.Grant.Record.insertion(Licensing.Grant.Record(asked.grant)).execute(connection)
        return asked.grant
    }
}

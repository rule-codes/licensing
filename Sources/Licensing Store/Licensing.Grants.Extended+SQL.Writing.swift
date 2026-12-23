public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Extended: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Licensing.Grant? {
        let (payment, until) = (asked.payment, asked.until)
        guard let held = try Licensing.Grant.Record.of(payment).fetch.one(connection), held.amount == 0 else { return nil }
        try Licensing.Grant.Record.extending(payment, until: until).execute(connection)
        var grant = Licensing.Grant(held)
        grant.until = until
        grant.reminded = nil
        return grant
    }
}

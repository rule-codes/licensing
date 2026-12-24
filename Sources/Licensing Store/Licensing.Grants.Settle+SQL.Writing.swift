public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Settle: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) {
        if try Licensing.Payout.Record.of(asked.payout).fetch.one(connection) != nil { return }
        try Licensing.Payout.Record.insertion(Licensing.Payout.Record(asked.payout, reference: asked.reference, paid: asked.moment)).execute(connection)
    }
}

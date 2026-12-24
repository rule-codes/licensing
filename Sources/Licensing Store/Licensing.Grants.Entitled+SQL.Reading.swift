public import ISO_9075_3
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Grants.Entitled: SQL.Reading {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.`3`.Error) -> [Licensing.Grant] {
        try Licensing.Grant.Record.held(by: asked.holder)
            .where { $0.test.eq(false) }
            .order { ($0.since.desc(), $0.payment.desc()) }
            .fetch.all(connection)
            .map(Licensing.Grant.init)
    }
}

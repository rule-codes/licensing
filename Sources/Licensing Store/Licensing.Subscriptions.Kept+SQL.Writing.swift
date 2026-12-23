public import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface

extension Licensing.Subscriptions.Kept: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(ISO.`9075`.Error) -> Licensing.Usage.Report {
        let report = asked.report
        if let held = try Licensing.Usage.Record.of(report.usage.holder, over: report.usage.day).fetch.one(connection) {
            return Licensing.Usage.Report(held)
        }
        try Licensing.Usage.Record.insertion(Licensing.Usage.Record(report)).execute(connection)
        return report
    }
}

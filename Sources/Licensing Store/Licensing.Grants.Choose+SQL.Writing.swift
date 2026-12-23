import ISO_8601
import ISO_9075_Call_Level_Interface
public import Licensing
import Licensing_SQL
public import SQL
public import SQL_Interface
import Time

extension Licensing.Grants.Choose: SQL.Writing {
    public static func answer(_ asked: Input, _ connection: borrowing some SQL.Connection, in _: Void) throws(Licensing.Unavailable) {
        let chosen: Swift.Bool
        do throws(ISO.`9075`.Error) {
            chosen = try keep(asked, connection)
        } catch {
            throw Licensing.Unavailable(error)
        }
        guard chosen else { throw Licensing.Unavailable() }
    }

    private static func keep(_ asked: Input, _ connection: borrowing some SQL.Connection) throws(ISO.`9075`.Error) -> Swift.Bool {
        let (creator, rhythm, moment) = (asked.creator, asked.rhythm, asked.moment)
        let held = try Licensing.Payout.Schedule(Licensing.Payout.Schedule.Record.of(creator).fetch.all(connection))
        guard held.chosen != rhythm else { return true }
        let paid = try Licensing.Payout.Record.latest(of: creator).fetch.one(connection)?.ends
        let change: Licensing.Payout.Schedule.Change
        do throws(ISO.`8601`.CalendarDate.Error) {
            change = try held.choosing(rhythm, at: moment, paid: paid)
        } catch {
            return false
        }
        try Licensing.Payout.Schedule.Record.superseded(creator, by: change, at: moment).delete().execute(connection)
        try Licensing.Payout.Schedule.Record
            .insertion(Licensing.Payout.Schedule.Record(creator: creator, since: change.since, rhythm: change.rhythm.rawValue))
            .execute(connection)
        return true
    }
}

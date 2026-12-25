import ISO_9075_3
import Licensing
import Licensing_SQL
import SQL

extension Licensing.Subscription {
    init(reading record: Record) throws(ISO.`9075`.`3`.Error) {
        do throws(SQL.Unreadable) {
            self = try record.value()
        } catch {
            throw .decoding("\(error)")
        }
    }
}

import ISO_9075_2
import ISO_9075_3
import SQLite
import SQLite_SQL

extension SQLite.Database {
    func spoil(with statement: String) async throws(ISO.`9075`.`3`.Error) {
        _ = try await execute(ISO.`9075`.`2`.Fragment(statement))
    }
}

public import ISO_9075_Call_Level_Interface
public import SQL
import SQL_Macros
public import SQL_Migrations

extension Licensing {

    public enum Schema {}
}

extension Licensing.Schema {
    public static func migrator<Database: ISO.`9075`.Database>() -> SQL.Migrator<Database> {
        var migrator = SQL.Migrator<Database>()
        migrator.register("Grants") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "grants" (
                        "payment" TEXT NOT NULL PRIMARY KEY,
                        "number" TEXT NOT NULL,
                        "licensee" TEXT NOT NULL,
                        "email" TEXT NOT NULL,
                        "plan" TEXT NOT NULL,
                        "term" TEXT NOT NULL,
                        "amount" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "since" BIGINT NOT NULL,
                        "subscription" TEXT,
                        "test" BOOLEAN NOT NULL,
                        "scope" TEXT,
                        "until" BIGINT,
                        "dependencies" TEXT NOT NULL DEFAULT '',
                        "mailed" BIGINT,
                        "ended" BIGINT
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(
                #sql(
                    """
                    CREATE INDEX "grantsBySubscription" ON "grants" ("subscription")
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(
                #sql(
                    """
                    CREATE INDEX "grantsByEmail" ON "grants" ("email")
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Receipts") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "receipts" (
                        "id" TEXT NOT NULL PRIMARY KEY,
                        "payment" TEXT,
                        "subscription" TEXT,
                        "amount" BIGINT NOT NULL,
                        "tax" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "moment" BIGINT NOT NULL,
                        "test" BOOLEAN NOT NULL
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Grant holders") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "holder" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "customer" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"CREATE INDEX "grantsByHolder" ON "grants" ("holder")"#, as: Void.self).query)
        }
        migrator.register("Grant reminders") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "reminded" BIGINT"#, as: Void.self).query)
        }
        migrator.register("Subscriptions") { (connection: borrowing Database.Connection) throws(ISO.`9075`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "subscriptions" (
                        "id" TEXT NOT NULL PRIMARY KEY,
                        "holder" TEXT NOT NULL,
                        "customer" TEXT NOT NULL,
                        "price" TEXT NOT NULL,
                        "since" BIGINT NOT NULL,
                        "test" BOOLEAN NOT NULL,
                        "until" BIGINT,
                        "opened" BIGINT,
                        "closed" BIGINT
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(#sql(#"CREATE INDEX "subscriptionsByHolder" ON "subscriptions" ("holder")"#, as: Void.self).query)
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "usage" (
                        "holder" TEXT NOT NULL,
                        "day" BIGINT NOT NULL,
                        "units" BIGINT NOT NULL,
                        "subscription" TEXT NOT NULL,
                        "customer" TEXT NOT NULL,
                        "sent" BIGINT,
                        PRIMARY KEY ("holder", "day")
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        return migrator
    }

    public static func migrate<Database: ISO.`9075`.Database>(_ database: Database) async throws(SQL.Migrator<Database>.Error) {
        try await migrator().migrate(database)
    }
}

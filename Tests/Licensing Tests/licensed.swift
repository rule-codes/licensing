import ISO_8601_1
import Licensing
import Package
import Time

func licensed(
    product: Package.Product.Name,
    email: Licensing.Email,
    purchase: String,
    at instant: Time.Instant
) -> Licensing.License {
    do throws(ISO.`8601`.`1`.CalendarDate.Error) {
        return try Licensing.License(product: product, email: email, purchase: purchase, at: instant)
    } catch {
        preconditionFailure("a test buys in a year of four digits")
    }
}

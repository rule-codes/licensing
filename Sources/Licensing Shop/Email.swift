#if Shop
    import Email
    import IETF_RFC_5322
    import Licensing
    import Mail
    import Time

    extension Email::Email {
        init(_ letter: Licensing.Shop.Letter, from seller: Licensing.Shop.Seller, at now: Time.Instant) throws(Mail.Undelivered) {
            guard let to = letter.to.address else { throw .unsupported(.to) }
            do {
                let body = try Email::Email(
                    to: [to],
                    from: seller.sender,
                    subject: letter.subject,
                    text: letter.text,
                    html: letter.html,
                    date: IETF.RFC.`5322`.DateTime(secondsSinceEpoch: now.seconds)
                )
                try self.init(
                    to: body.to,
                    from: body.from,
                    replyTo: seller.support,
                    bcc: letter.copied ? [seller.support] : nil,
                    date: body.date,
                    subject: body.subject,
                    body: body.body
                )
            } catch {
                throw .unsupported(.html)
            }
        }
    }
#endif

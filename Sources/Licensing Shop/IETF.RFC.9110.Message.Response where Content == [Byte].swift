#if Shop
    import Byte
    import HTML
    import HTTP
    import HTTP_Server
    import IETF_RFC_9110
    import Licensing

    extension IETF.RFC.`9110`.Message.Response where Content == [Byte] {
        static var unconfigured: Self { Self(text: "not configured\n", status: .serviceUnavailable) }

        static func page(_ page: Licensing.Shop.Page<some HTML.View>) -> Self {
            let html: String
            do throws(HTML.Render.Configuration.Error) {
                html = try String(page)
            } catch {
                return Self(text: "unavailable\n", status: .internalServerError)
            }
            var response = Self(html: html)
            response.headers.append(
                IETF.RFC.`9110`.Field(
                    name: IETF.RFC.`9110`.Field.Name(unchecked: "Content-Security-Policy"),
                    value: IETF.RFC.`9110`.Field.Value(unchecked: "default-src 'none'; style-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'")
                )
            )
            return response
        }
    }
#endif

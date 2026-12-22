#if API
    import Coder
    import HTTP
    import HTTP_Router
    import Package

    extension Package.Product.Name {
        static var segment: Map<Swift.String, Self, HTTP.Router.Error>.Coder<HTTP.Segment.Value<Swift.String>> {
            Map.Coder(
                upstream: HTTP.Segment.Value<Swift.String>(),
                forward: { (text: consuming Swift.String) throws(HTTP.Router.Error) in Self(text) },
                backward: { (name: borrowing Self) throws(HTTP.Router.Error) in name.underlying }
            )
        }
    }
#endif

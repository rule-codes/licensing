public import Licensing
public import Time

extension Licensing {
    public typealias Seconds = Time.Instant.Offset<Time.Epoch.Unix, Time.Second>
}

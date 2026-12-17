public struct Descriptor: RawRepresentable, Sendable {
    public let rawValue: Int32

    public init?(rawValue: Int32) {
        guard rawValue >= 0 else {
            return nil
        }
        self.rawValue = rawValue
    }

    public var flags: Int32 {
        get { return descriptorFcntl(rawValue, F_GETFD, 0) }
        nonmutating set { _ = descriptorFcntl(rawValue, F_SETFD, newValue) }
    }

    public var status: Int32 {
        get { return descriptorFcntl(rawValue, F_GETFL, 0) }
        nonmutating set { _ = descriptorFcntl(rawValue, F_SETFL, newValue) }
    }
}

// `fcntl` is variadic and cannot be called from Embedded Swift, so the
// fixed-argument form is declared directly.
@_silgen_name("fcntl")
private func descriptorFcntl(
    _ descriptor: Int32,
    _ command: Int32,
    _ argument: Int32
) -> Int32

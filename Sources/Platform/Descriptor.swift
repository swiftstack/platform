public struct Descriptor: RawRepresentable, Sendable {
    public let rawValue: Int32

    public init?(rawValue: Int32) {
        guard rawValue >= 0 else {
            return nil
        }
        self.rawValue = rawValue
    }

    public var flags: Int32 {
        get {
            #if hasFeature(Embedded)
            descriptorFcntl(rawValue, F_GETFD, 0)
            #else
            fcntl(rawValue, F_GETFD, 0)
            #endif
        }
        nonmutating set {
            #if hasFeature(Embedded)
            _ = descriptorFcntl(rawValue, F_SETFD, newValue)
            #else
            _ = fcntl(rawValue, F_SETFD, newValue)
            #endif
        }
    }

    public var status: Int32 {
        get {
            #if hasFeature(Embedded)
            descriptorFcntl(rawValue, F_GETFL, 0)
            #else
            fcntl(rawValue, F_GETFL, 0)
            #endif
        }
        nonmutating set {
            #if hasFeature(Embedded)
            _ = descriptorFcntl(rawValue, F_SETFL, newValue)
            #else
            _ = fcntl(rawValue, F_SETFL, newValue)
            #endif
        }
    }
}

#if hasFeature(Embedded)
// `fcntl` is variadic and cannot be called from Embedded Swift, so the
// fixed-argument form is declared directly.
@_silgen_name("fcntl")
private func descriptorFcntl(
    _ descriptor: Int32,
    _ command: Int32,
    _ argument: Int32
) -> Int32
#endif

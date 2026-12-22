import Synchronization

public struct Descriptor: ~Copyable, Sendable {
    private struct State {
        var fd: Int32
        var id: UInt64
    }

    private static let nextID = Mutex<UInt64>(1)
    private let state: LockedState<State>

    private static func makeID() -> UInt64 {
        nextID.withLock { next in
            let id = next
            next &+= 1
            return id
        }
    }

    /// Creates a closed descriptor.
    public init() {
        state = LockedState(State(fd: -1, id: Descriptor.makeID()))
    }

    /// Takes ownership of `fd`.
    public init?(owning fd: Int32) {
        guard fd >= 0 else {
            return nil
        }
        state = LockedState(State(fd: fd, id: Descriptor.makeID()))
    }

    public var isClosed: Bool {
        state.withLock { $0.fd < 0 }
    }

    @_spi(PlatformSystem)
    public var rawValue: Int32 {
        state.withLock { $0.fd }
    }

    public func close() throws {
        let fd = take()
        guard fd >= 0 else {
            return
        }
        try system {
            Platform.close(fd)
        }
    }

    deinit {
        let fd = take()
        if fd >= 0 {
            _ = Platform.close(fd)
        }
    }

    private func take() -> Int32 {
        state.withLock { state in
            let fd = state.fd
            state.fd = -1
            return fd
        }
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

@_spi(PlatformSystem)
extension Descriptor {
    public struct Handle: Sendable, Hashable {
        let fd: Int32
        public let token: UInt64

        init(fd: Int32, token: UInt64) {
            self.fd = fd
            self.token = token
        }

        public static func == (lhs: Handle, rhs: Handle) -> Bool {
            return lhs.token == rhs.token
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(token)
        }
    }

    public var handle: Handle {
        state.withLock { state in
            Handle(fd: state.fd, token: state.id)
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

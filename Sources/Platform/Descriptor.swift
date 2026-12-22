import Synchronization

public struct Descriptor: ~Copyable, Sendable {
    private struct State {
        var fd: Int32
    }

    private let state: Mutex<State>

    /// Creates a closed descriptor.
    public init() {
        state = Mutex(State(fd: -1))
    }

    /// Takes ownership of `fd`.
    public init?(owning fd: Int32) {
        guard fd >= 0 else {
            return nil
        }
        state = Mutex(State(fd: fd))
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

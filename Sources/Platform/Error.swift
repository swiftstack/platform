public struct SystemError: Error, Equatable {
    public let number: Int

    public init(number: Int = .init(currentErrno())) {
        self.number = number
    }
}

extension SystemError: CustomStringConvertible {
    public var description: String {
        .init(cString: strerror(Int32(number)))
    }
}

@usableFromInline
func currentErrno() -> Int32 {
    // `errno` is a macro and is not imported in Embedded Swift.
    #if os(Linux)
    __errno_location().pointee
    #else
    __error().pointee
    #endif
}

@_spi(PlatformSystem)
public func interrupted() -> Bool {
    currentErrno() == EINTR
}

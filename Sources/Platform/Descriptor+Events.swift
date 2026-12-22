#if os(Linux)
@_spi(PlatformSystem)
public func makeEpoll(flags: Int32) throws -> Descriptor {
    let fd = try system {
        Platform.epoll_create1(flags)
    }
    guard let descriptor = Descriptor(owning: fd) else {
        throw SystemError(number: Int(EINVAL))
    }
    return descriptor
}

@_spi(PlatformSystem)
public func epollWait(
    _ descriptor: borrowing Descriptor,
    into events: inout MutableSpan<epoll_event>,
    timeout: Int32
) -> Int32 {
    return events.withUnsafeMutableBufferPointer { buffer in
        guard let baseAddress = buffer.baseAddress else {
            return 0
        }
        return Platform.epoll_wait(
            descriptor.rawValue,
            baseAddress,
            Int32(buffer.count),
            timeout)
    }
}

@_spi(PlatformSystem)
public func epollControl(
    _ descriptor: borrowing Descriptor,
    operation: Int32,
    target: Int32,
    event: inout epoll_event
) -> Int32 {
    return Platform.epoll_ctl(
        descriptor.rawValue,
        operation,
        target,
        &event)
}
#endif

#if os(macOS) || os(iOS)
@_spi(PlatformSystem)
public func makeKqueue() throws -> Descriptor {
    let fd = try system {
        Platform.kqueue()
    }
    guard let descriptor = Descriptor(owning: fd) else {
        throw SystemError(number: Int(EINVAL))
    }
    return descriptor
}

@_spi(PlatformSystem)
public func keventWait(
    _ descriptor: borrowing Descriptor,
    into events: inout MutableSpan<kevent>,
    timeout: timespec?
) -> Int32 {
    return events.withUnsafeMutableBufferPointer { buffer in
        guard let baseAddress = buffer.baseAddress else {
            return 0
        }
        if var timeout {
            return kevent(
                descriptor.rawValue,
                nil,
                0,
                baseAddress,
                Int32(buffer.count),
                &timeout)
        }
        return kevent(
            descriptor.rawValue,
            nil,
            0,
            baseAddress,
            Int32(buffer.count),
            nil)
    }
}

@_spi(PlatformSystem)
public func keventSubmit(
    _ descriptor: borrowing Descriptor,
    change: inout kevent
) -> Int32 {
    var timeout = timespec(tv_sec: 0, tv_nsec: 0)
    return kevent(
        descriptor.rawValue,
        &change,
        1,
        nil,
        0,
        &timeout)
}
#endif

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
    target: Descriptor.Handle,
    mask: UInt32
) -> Int32 {
    var event = epoll_event(
        events: mask,
        data: epoll_data_t(u64: target.token))
    return Platform.epoll_ctl(
        descriptor.rawValue,
        operation,
        target.fd,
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
    target: Descriptor.Handle,
    filter: Int16,
    flags: UInt16
) -> Int32 {
    var change = kevent(
        ident: UInt(target.fd),
        filter: filter,
        flags: flags,
        fflags: 0,
        data: 0,
        udata: UnsafeMutableRawPointer(bitPattern: UInt(target.token)))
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

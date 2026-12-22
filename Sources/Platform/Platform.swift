#if os(Linux)
    @_exported import Glibc
    @_exported import CEpoll
#else
    @_exported import Darwin.C
#endif

public func open(
    _ path: String,
    flags: Int32,
    permissions: mode_t = 0
) throws -> Descriptor {
    let descriptor = try path.withCString { pointer in
        try system {
            #if hasFeature(Embedded)
            descriptorOpen(pointer, flags, permissions)
            #else
            open(pointer, flags, permissions)
            #endif
        }
    }
    guard let descriptor = Descriptor(owning: descriptor) else {
        throw SystemError(number: Int(EINVAL))
    }
    return descriptor
}

public func read(
    _ descriptor: borrowing Descriptor,
    to buffer: inout MutableSpan<UInt8>
) throws -> Int {
    try buffer.withMutableRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            return 0
        }
        return try read(descriptor, pointer, count)
    }
}

public func write(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>
) throws -> Int {
    try bytes.withRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            return 0
        }
        return try write(descriptor, pointer, count)
    }
}

public func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    flags: Int32 = 0
) throws -> Int {
    try bytes.withRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(descriptor, pointer, count, flags: flags)
    }
}

public func receive(
    _ descriptor: borrowing Descriptor,
    to buffer: inout MutableSpan<UInt8>,
    flags: Int32 = 0
) throws -> Int {
    try buffer.withMutableRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            return 0
        }
        return try receive(
            descriptor,
            to: pointer,
            count: count,
            flags: flags)
    }
}

public func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    to address: sockaddr_in,
    flags: Int32 = 0
) throws -> Int {
    try send(
        descriptor,
        bytes,
        to: address,
        length: socklen_t(MemoryLayout<sockaddr_in>.size),
        flags: flags)
}

public func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    to address: sockaddr_in6,
    flags: Int32 = 0
) throws -> Int {
    try send(
        descriptor,
        bytes,
        to: address,
        length: socklen_t(MemoryLayout<sockaddr_in6>.size),
        flags: flags)
}

public func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    to address: sockaddr_un,
    flags: Int32 = 0
) throws -> Int {
    try send(
        descriptor,
        bytes,
        to: address,
        length: socklen_t(MemoryLayout<sockaddr_un>.size),
        flags: flags)
}

public func receive(
    _ descriptor: borrowing Descriptor,
    to buffer: inout MutableSpan<UInt8>,
    from storage: inout sockaddr_storage,
    flags: Int32 = 0
) throws -> Int {
    var size = socklen_t(MemoryLayout<sockaddr_storage>.size)
    return try withUnsafeMutablePointer(to: &storage) { pointer in
        try receive(
            descriptor,
            to: &buffer,
            from: UnsafeMutableRawPointer(pointer)
                .assumingMemoryBound(to: sockaddr.self),
            length: &size,
            flags: flags)
    }
}

// MARK: - private

@inline(always)
@discardableResult
private func read(
    _ descriptor: borrowing Descriptor,
    _ buffer: UnsafeMutableRawPointer?,
    _ count: Int
) throws -> Int {
    try system {
        Platform.read(descriptor.rawValue, buffer, count)
    }
}

@inline(always)
@discardableResult
private func write(
    _ descriptor: borrowing Descriptor,
    _ bytes: UnsafeRawPointer?,
    _ count: Int
) throws -> Int {
    try system {
        Platform.write(descriptor.rawValue, bytes, count)
    }
}

private func send<T>(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    to address: T,
    length: socklen_t,
    flags: Int32
) throws -> Int {
    var address = address
    return try withUnsafePointer(to: &address) { pointer in
        try send(
            descriptor,
            bytes,
            to: UnsafeRawPointer(pointer)
                .assumingMemoryBound(to: sockaddr.self),
            length: length,
            flags: flags)
    }
}

private func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: Span<UInt8>,
    to address: UnsafePointer<sockaddr>,
    length: socklen_t,
    flags: Int32 = 0
) throws -> Int {
    try bytes.withRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(
            descriptor,
            pointer,
            count: count,
            to: address,
            length: length,
            flags: flags)
    }
}

private func receive(
    _ descriptor: borrowing Descriptor,
    to buffer: inout MutableSpan<UInt8>,
    from address: UnsafeMutablePointer<sockaddr>,
    length: inout socklen_t,
    flags: Int32 = 0
) throws -> Int {
    try buffer.withMutableRawPointer { pointer, count in
        guard let pointer, count > 0 else {
            throw SystemError(number: Int(EINVAL))
        }
        return try receive(
            descriptor,
            to: pointer,
            count: count,
            from: address,
            length: &length,
            flags: flags)
    }
}

@inline(always)
@discardableResult
private func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: UnsafeRawPointer?,
    _ count: Int,
    flags: Int32 = 0
) throws -> Int {
    try system {
        Platform.send(descriptor.rawValue, bytes, count, flags)
    }
}

@inline(always)
@discardableResult
private func receive(
    _ descriptor: borrowing Descriptor,
    to buffer: UnsafeMutableRawPointer?,
    count: Int,
    flags: Int32 = 0
) throws -> Int {
    try system {
        Platform.recv(descriptor.rawValue, buffer, count, flags)
    }
}

@inline(always)
@discardableResult
private func send(
    _ descriptor: borrowing Descriptor,
    _ bytes: UnsafeRawPointer?,
    count: Int,
    to address: UnsafePointer<sockaddr>,
    length: socklen_t,
    flags: Int32 = 0
) throws -> Int {
    try system {
        Platform.sendto(
            descriptor.rawValue,
            bytes,
            count,
            flags,
            address,
            length)
    }
}

@inline(always)
@discardableResult
private func receive(
    _ descriptor: borrowing Descriptor,
    to buffer: UnsafeMutableRawPointer?,
    count: Int,
    from address: UnsafeMutablePointer<sockaddr>,
    length: inout socklen_t,
    flags: Int32 = 0
) throws -> Int {
    try system {
        Platform.recvfrom(
            descriptor.rawValue,
            buffer,
            count,
            flags,
            address,
            &length)
    }
}

#if hasFeature(Embedded)
// `open` is variadic and cannot be called from Embedded Swift, so the
// fixed-argument form is declared directly.
@_silgen_name("open")
private func descriptorOpen(
    _ path: UnsafePointer<CChar>,
    _ flags: Int32,
    _ permissions: mode_t
) -> Int32
#endif

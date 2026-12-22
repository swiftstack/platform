
// MARK: - Pipe

@_spi(PlatformSystem)
public struct Pipe: ~Copyable, Sendable {
    public let read: Descriptor
    public let write: Descriptor

    init(read: consuming Descriptor, write: consuming Descriptor) {
        self.read = read
        self.write = write
    }
}

@_spi(PlatformSystem)
public func makePipe() throws -> Pipe {
    var fds: (Int32, Int32) = (-1, -1)
    try withUnsafeMutableBytes(of: &fds) { buffer in
        guard let baseAddress = buffer.baseAddress else {
            return
        }
        let pointer = baseAddress.assumingMemoryBound(to: Int32.self)
        try system { pipe(pointer) }
    }
    guard let read = Descriptor(owning: fds.0) else {
        _ = Platform.close(fds.1)
        throw SystemError(number: Int(EINVAL))
    }
    guard let write = Descriptor(owning: fds.1) else {
        do {
            try read.close()
        } catch {}
        throw SystemError(number: Int(EINVAL))
    }
    read.flags |= FD_CLOEXEC
    write.flags |= FD_CLOEXEC
    read.status |= O_NONBLOCK
    write.status |= O_NONBLOCK
    return Pipe(read: read, write: write)
}

// MARK: - Socket

public func openSocket(
    family: Int32,
    type: Int32,
    protocol number: Int32 = 0
) throws -> Descriptor {
    let fd = try system {
        Platform.socket(family, type, number)
    }
    guard let descriptor = Descriptor(owning: fd) else {
        throw SystemError(number: Int(EINVAL))
    }
    return descriptor
}

public func accept(_ descriptor: borrowing Descriptor) throws -> Descriptor {
    let fd = try system {
        Platform.accept(descriptor.rawValue, nil, nil)
    }
    guard let client = Descriptor(owning: fd) else {
        throw SystemError(number: Int(EINVAL))
    }
    return client
}

private func performAddressOperation<Address>(
    _ descriptor: borrowing Descriptor,
    _ address: Address,
    _ operation: (Int32, UnsafePointer<sockaddr>, socklen_t) -> Int32
) throws {
    var address = address
    try withUnsafePointer(to: &address) { pointer in
        let pointer = UnsafeRawPointer(pointer)
            .assumingMemoryBound(to: sockaddr.self)
        let size = socklen_t(MemoryLayout<Address>.size)
        _ = try system {
            operation(descriptor.rawValue, pointer, size)
        }
    }
}

public func bind(_ descriptor: borrowing Descriptor, to address: sockaddr_in) throws {
    try performAddressOperation(descriptor, address, Platform.bind)
}

public func bind(_ descriptor: borrowing Descriptor, to address: sockaddr_in6) throws {
    try performAddressOperation(descriptor, address, Platform.bind)
}

public func bind(_ descriptor: borrowing Descriptor, to address: sockaddr_un) throws {
    try performAddressOperation(descriptor, address, Platform.bind)
}

public func connect(_ descriptor: borrowing Descriptor, to address: sockaddr_in) throws {
    try performAddressOperation(descriptor, address, Platform.connect)
}

public func connect(_ descriptor: borrowing Descriptor, to address: sockaddr_in6) throws {
    try performAddressOperation(descriptor, address, Platform.connect)
}

public func connect(_ descriptor: borrowing Descriptor, to address: sockaddr_un) throws {
    try performAddressOperation(descriptor, address, Platform.connect)
}

public func listen(_ descriptor: borrowing Descriptor, backlog: Int32) throws {
    try system {
        Platform.listen(descriptor.rawValue, backlog)
    }
}

public func close(_ descriptor: borrowing Descriptor) throws {
    try descriptor.close()
}

public func getSocketOption(
    _ descriptor: borrowing Descriptor,
    _ option: Int32
) throws -> Int32 {
    var value: Int32 = 0
    var size = socklen_t(MemoryLayout<Int32>.size)
    try system {
        Platform.getsockopt(
            descriptor.rawValue,
            SOL_SOCKET,
            option,
            &value,
            &size)
    }
    return value
}

public func setSocketOption(
    _ descriptor: borrowing Descriptor,
    _ option: Int32,
    _ value: Int32
) throws {
    var value = value
    try system {
        Platform.setsockopt(
            descriptor.rawValue,
            SOL_SOCKET,
            option,
            &value,
            socklen_t(MemoryLayout<Int32>.size))
    }
}

public func socketError(_ descriptor: borrowing Descriptor) throws -> Int32 {
    return try getSocketOption(descriptor, SO_ERROR)
}

private func readSocketAddress(
    _ descriptor: borrowing Descriptor,
    _ operation: (
        Int32,
        UnsafeMutablePointer<sockaddr>?,
        UnsafeMutablePointer<socklen_t>?
    ) -> Int32
) throws -> sockaddr_storage {
    var storage = sockaddr_storage()
    var size = socklen_t(MemoryLayout<sockaddr_storage>.size)
    try withUnsafeMutablePointer(to: &storage) { pointer in
        let address = UnsafeMutableRawPointer(pointer)
            .assumingMemoryBound(to: sockaddr.self)
        _ = try system {
            operation(descriptor.rawValue, address, &size)
        }
    }
    return storage
}

public func localSocketAddress(
    _ descriptor: borrowing Descriptor
) throws -> sockaddr_storage {
    try readSocketAddress(descriptor, Platform.getsockname)
}

public func peerSocketAddress(
    _ descriptor: borrowing Descriptor
) throws -> sockaddr_storage {
    try readSocketAddress(descriptor, Platform.getpeername)
}

// MARK: - File descriptor

public func fileStatus(_ descriptor: borrowing Descriptor) throws -> stat {
    var status = stat()
    try system {
        Platform.fstat(descriptor.rawValue, &status)
    }
    return status
}

public func setFilePermissions(
    _ descriptor: borrowing Descriptor,
    _ mode: mode_t
) throws {
    try system {
        Platform.fchmod(descriptor.rawValue, mode)
    }
}

public func fileSeek(
    _ descriptor: borrowing Descriptor,
    offset: Int64,
    origin: Int32
) throws -> Int64 {
    let result = try system {
        Platform.lseek(descriptor.rawValue, off_t(offset), origin)
    }
    return Int64(result)
}

public func fileSync(_ descriptor: borrowing Descriptor) throws {
    try system {
        Platform.fsync(descriptor.rawValue)
    }
}

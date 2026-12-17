extension Descriptor {
    public func send(
        bytes: Span<UInt8>,
        flags: Int32 = 0
    ) throws -> Int {
        let (pointer, count) = bytes.withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(bytes: pointer, count: count, flags: flags)
    }

    public func receive(
        to buffer: inout MutableSpan<UInt8>,
        flags: Int32 = 0
    ) throws -> Int {
        let (pointer, count) = buffer.withUnsafeMutableBufferPointer {
            buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try receive(to: pointer, count: count, flags: flags)
    }

    public func send(
        bytes: Span<UInt8>,
        to address: sockaddr_in,
        flags: Int32 = 0
    ) throws -> Int {
        try sendAddress(
            bytes: bytes,
            to: address,
            length: socklen_t(MemoryLayout<sockaddr_in>.size),
            flags: flags)
    }

    public func send(
        bytes: Span<UInt8>,
        to address: sockaddr_in6,
        flags: Int32 = 0
    ) throws -> Int {
        try sendAddress(
            bytes: bytes,
            to: address,
            length: socklen_t(MemoryLayout<sockaddr_in6>.size),
            flags: flags)
    }

    public func send(
        bytes: Span<UInt8>,
        to address: sockaddr_un,
        flags: Int32 = 0
    ) throws -> Int {
        try sendAddress(
            bytes: bytes,
            to: address,
            length: socklen_t(MemoryLayout<sockaddr_un>.size),
            flags: flags)
    }

    public func receive(
        to buffer: inout MutableSpan<UInt8>,
        from storage: inout sockaddr_storage,
        flags: Int32 = 0
    ) throws -> Int {
        var size = socklen_t(MemoryLayout<sockaddr_storage>.size)
        return try withUnsafeMutablePointer(to: &storage) { pointer in
            try receive(
                to: &buffer,
                from: UnsafeMutableRawPointer(pointer)
                    .assumingMemoryBound(to: sockaddr.self),
                length: &size,
                flags: flags)
        }
    }

    private func sendAddress<T>(
        bytes: Span<UInt8>,
        to address: T,
        length: socklen_t,
        flags: Int32
    ) throws -> Int {
        var address = address
        return try withUnsafePointer(to: &address) { pointer in
            try send(
                bytes: bytes,
                to: UnsafeRawPointer(pointer)
                    .assumingMemoryBound(to: sockaddr.self),
                length: length,
                flags: flags)
        }
    }

    private func send(
        bytes: Span<UInt8>,
        to address: UnsafePointer<sockaddr>,
        length: socklen_t,
        flags: Int32 = 0
    ) throws -> Int {
        let (pointer, count) = bytes.withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(
            bytes: pointer,
            count: count,
            to: address,
            length: length,
            flags: flags)
    }

    private func receive(
        to buffer: inout MutableSpan<UInt8>,
        from address: UnsafeMutablePointer<sockaddr>,
        length: inout socklen_t,
        flags: Int32 = 0
    ) throws -> Int {
        let (pointer, count) = buffer.withUnsafeMutableBufferPointer {
            buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            throw SystemError(number: Int(EINVAL))
        }
        return try receive(
            to: pointer,
            count: count,
            from: address,
            length: &length,
            flags: flags)
    }

    @inline(__always)
    @discardableResult
    private func send(
        bytes: UnsafeRawPointer,
        count: Int,
        flags: Int32 = 0
    ) throws -> Int {
        try system {
            Platform.send(rawValue, bytes, count, flags)
        }
    }

    @inline(__always)
    @discardableResult
    private func receive(
        to buffer: UnsafeMutableRawPointer,
        count: Int,
        flags: Int32 = 0
    ) throws -> Int {
        try system {
            Platform.recv(rawValue, buffer, count, flags)
        }
    }

    @inline(__always)
    @discardableResult
    private func send(
        bytes: UnsafeRawPointer,
        count: Int,
        to address: UnsafePointer<sockaddr>,
        length: socklen_t,
        flags: Int32 = 0
    ) throws -> Int {
        try system {
            Platform.sendto(
                rawValue,
                bytes,
                count,
                flags,
                address,
                length)
        }
    }

    @inline(__always)
    @discardableResult
    private func receive(
        to buffer: UnsafeMutableRawPointer,
        count: Int,
        from address: UnsafeMutablePointer<sockaddr>,
        length: inout socklen_t,
        flags: Int32 = 0
    ) throws -> Int {
        try system {
            Platform.recvfrom(
                rawValue,
                buffer,
                count,
                flags,
                address,
                &length)
        }
    }
}

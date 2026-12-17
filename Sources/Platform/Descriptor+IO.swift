extension Descriptor {
    public static func open(
        _ path: String,
        flags: Int32,
        permissions: mode_t = 0
    ) throws -> Descriptor {
        let descriptor = try path.withCString { pointer in
            try system {
                descriptorOpen(pointer, flags, permissions)
            }
        }
        guard let descriptor = Descriptor(rawValue: descriptor) else {
            throw SystemError(number: Int(EINVAL))
        }
        return descriptor
    }

    public func read(
        to buffer: inout MutableSpan<UInt8>
    ) throws -> Int {
        try buffer.withMutableRawPointer { pointer, count in
            guard let pointer, count > 0 else {
                return 0
            }
            return try system {
                Platform.read(rawValue, pointer, count)
            }
        }
    }

    public func write(
        _ bytes: Span<UInt8>
    ) throws -> Int {
        try bytes.withRawPointer { pointer, count in
            guard let pointer, count > 0 else {
                return 0
            }
            return try system {
                Platform.write(rawValue, pointer, count)
            }
        }
    }
}

// `open` is variadic and cannot be called from Embedded Swift, so the
// fixed-argument form is declared directly.
@_silgen_name("open")
private func descriptorOpen(
    _ path: UnsafePointer<CChar>,
    _ flags: Int32,
    _ permissions: mode_t
) -> Int32

extension Descriptor {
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

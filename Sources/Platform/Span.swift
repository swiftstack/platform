extension Span where Element == UInt8 {
    @inline(always)
    func withRawPointer<Result>(
        _ body: (UnsafeRawPointer?, Int) throws -> Result
    ) rethrows -> Result {
        let (pointer, count) = withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        return try body(pointer, count)
    }
}

extension MutableSpan where Element == UInt8 {
    @inline(always)
    mutating func withMutableRawPointer<Result>(
        _ body: (UnsafeMutableRawPointer?, Int) throws -> Result
    ) rethrows -> Result {
        let (pointer, count) = withUnsafeMutableBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        return try body(pointer, count)
    }
}

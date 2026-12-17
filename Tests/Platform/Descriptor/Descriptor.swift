import Testing
import Platform

@Test("Descriptor.flags & status")
func descriptorOptions() throws {
    let descriptor = try Descriptor.open("/dev/null", flags: O_RDONLY)
    defer { _ = Platform.close(descriptor.rawValue) }

    #expect(descriptor.flags & FD_CLOEXEC == 0)
    descriptor.flags |= FD_CLOEXEC
    #expect(descriptor.flags & FD_CLOEXEC != 0)

    let status = descriptor.status
    descriptor.status = status
    #expect(descriptor.status == status)
}

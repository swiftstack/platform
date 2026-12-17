import Testing
import Platform

@Test("Descriptor.flags & status")
func descriptorOptions() throws {
    let fd = try system { Platform.open("/dev/null", O_RDONLY) }
    defer { _ = Platform.close(fd) }
    let descriptor = try #require(Descriptor(rawValue: fd))

    #expect(descriptor.flags & FD_CLOEXEC == 0)
    descriptor.flags |= FD_CLOEXEC
    #expect(descriptor.flags & FD_CLOEXEC != 0)

    let status = descriptor.status
    descriptor.status = status
    #expect(descriptor.status == status)
}

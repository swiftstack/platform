#if os(Linux)
private func pthread_main_np() -> Int32 { syscall(186) == getpid() ? 1 : 0 }

private let syscall: @convention(c) (Int) -> Int = {
    try! resolve(function: "syscall")
}()
#endif

public struct Thread {
    public static var isMain: Bool { pthread_main_np() != 0 }
}

private final class ThreadContext: @unchecked Sendable {
    let body: @Sendable () -> Void

    init(_ body: @escaping @Sendable () -> Void) {
        self.body = body
    }
}

extension Thread {
    public static func detach(_ body: @escaping @Sendable () -> Void) {
        let context = Unmanaged.passRetained(
            ThreadContext(body)).toOpaque()
        #if os(Linux)
        var thread = pthread_t()
        #else
        var thread: pthread_t? = nil
        #endif
        let result = pthread_create(
            &thread,
            nil,
            { pointer in
                #if os(Linux)
                let pointer = pointer!
                #endif
                let context = Unmanaged<ThreadContext>
                    .fromOpaque(pointer)
                    .takeRetainedValue()
                context.body()
                return nil
            },
            context)
        guard result == 0 else {
            Unmanaged<ThreadContext>.fromOpaque(context).release()
            fatalError("pthread_create failed")
        }
        #if os(Linux)
        pthread_detach(thread)
        #else
        guard let thread else {
            fatalError("pthread_create returned nil thread")
        }
        pthread_detach(thread)
        #endif
    }
}

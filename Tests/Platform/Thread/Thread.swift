import Testing
import Platform
import Synchronization
import _Concurrency

@Test("Thread.isMain")
func isMainThread() async throws {
    await { @MainActor in
        #expect(Thread.isMain == true)
    }()
}

@Test("Thread.detach")
func detachThread() async throws {
    let finished = Mutex(false)
    Thread.detach {
        finished.withLock { $0 = true }
    }

    var isFinished = false
    for _ in 0..<100 {
        if finished.withLock({ $0 }) {
            isFinished = true
            break
        }
        try await Task.sleep(for: .milliseconds(1))
    }
    #expect(isFinished)
}

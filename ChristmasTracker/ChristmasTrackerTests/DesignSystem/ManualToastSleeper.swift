//
//  ManualToastSleeper.swift
//  ChristmasTrackerTests
//
//  LST1-5b: a sleeper the test controls. A sleep suspends until the test calls `advance()`; nothing waits on
//  a real clock. A cancelled sleep throws, as the live sleeper does.
//

import Foundation
@testable import ChristmasTracker

actor ManualToastSleeper: ToastSleeping {
    private(set) var requested: [Duration] = []
    private var waiters: [(id: Int, continuation: CheckedContinuation<Void, any Error>)] = []
    private var nextWaiterID = 0

    func sleep(for duration: Duration) async throws {
        requested.append(duration)
        let id = nextWaiterID
        nextWaiterID += 1
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                waiters.append((id, continuation))
            }
        } onCancel: {
            Task { await self.cancelWaiter(id) }
        }
    }

    /// Ends every pending sleep as if its time had passed.
    func advance() {
        let pending = waiters
        waiters = []
        for waiter in pending { waiter.continuation.resume() }
    }

    private func cancelWaiter(_ id: Int) {
        guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
        let waiter = waiters.remove(at: index)
        waiter.continuation.resume(throwing: CancellationError())
    }

    var requestCount: Int { requested.count }
}

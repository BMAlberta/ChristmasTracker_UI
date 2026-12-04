//
//  UncancellableToastSleeper.swift
//  ChristmasTrackerTests
//
//  LST1-5b: a sleeper that ignores cancellation: a sleep only ends when the test ends it, and it ends
//  normally even if its task was cancelled. It lets a test finish an older timer after a newer toast.
//

import Foundation
@testable import ChristmasTracker

actor UncancellableToastSleeper: ToastSleeping {
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private(set) var requestCount = 0

    func sleep(for duration: Duration) async throws {
        requestCount += 1
        await withCheckedContinuation { waiters.append($0) }
    }

    /// Ends only the oldest pending sleep.
    func finishOldest() {
        guard !waiters.isEmpty else { return }
        waiters.removeFirst().resume()
    }

    func finishAll() {
        let pending = waiters
        waiters = []
        for waiter in pending { waiter.resume() }
    }
}

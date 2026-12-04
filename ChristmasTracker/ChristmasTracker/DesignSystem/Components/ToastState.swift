//
//  ToastState.swift
//  ChristmasTracker
//
//  LST1-5b: the state behind the toast (design language 5.13): a short message for a reversible success,
//  shown for about two seconds and then gone. The timer is a structured Task over an injected sleeper, so
//  tests never wait on a real clock. A newer toast replaces the older one and restarts the timer; a stale
//  timer never clears a newer toast. Errors never use a toast.
//

import Foundation
import Observation

nonisolated struct ToastState: Equatable, Identifiable, Sendable {
    /// A new id for every shown toast, so the same words shown twice still announce twice.
    let id: Int
    let message: String

    /// What VoiceOver announces.
    var announcement: String { message }
}

/// What the toast looks like: the text colour inverted, a check icon, no elevation.
nonisolated enum ToastStyle {
    static let fillPair = ThemeColorPair(token: .textPrimary)
    static let labelPair = ThemeColorPair(token: .backgroundPrimary)
    static let icon = AppIcons.check
}

nonisolated enum ToastTransition: Equatable, Sendable {
    case fade, slideAndFade
}

nonisolated enum ToastMotion {
    /// Reduce Motion swaps the slide for a fade.
    static func transition(reduceMotion: Bool) -> ToastTransition {
        reduceMotion ? .fade : .slideAndFade
    }

    /// Reduce Motion keeps a brief fade (the toast still needs to appear and go); it never slides.
    static func animation(reduceMotion: Bool) -> ToastAnimation {
        reduceMotion ? .briefFade : .standard
    }

    /// Length of the Reduce Motion fade, in seconds.
    static let briefFadeDuration: TimeInterval = 0.15
}

nonisolated enum ToastAnimation: Equatable, Sendable {
    case briefFade, standard
}

/// Something that waits for a duration; the live one sleeps, a test one waits for the test.
nonisolated protocol ToastSleeping: Sendable {
    func sleep(for duration: Duration) async throws
}

nonisolated struct LiveToastSleeper: ToastSleeping {
    func sleep(for duration: Duration) async throws {
        try await Task.sleep(for: duration)
    }
}

@MainActor
@Observable
final class ToastPresenter {
    /// "About 2 seconds" (design language 5.13).
    static let displayDuration: Duration = .seconds(2)

    private(set) var current: ToastState?

    @ObservationIgnored private let sleeper: any ToastSleeping
    @ObservationIgnored private let duration: Duration
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var nextID = 0

    init(sleeper: any ToastSleeping = LiveToastSleeper(), duration: Duration = ToastPresenter.displayDuration) {
        self.sleeper = sleeper
        self.duration = duration
    }

    /// Shows `message` for the display time. Blank messages are ignored.
    func show(_ message: String) {
        let words = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { return }
        timer?.cancel()
        nextID += 1
        let toast = ToastState(id: nextID, message: words)
        current = toast
        timer = Task { [weak self, sleeper, duration] in
            do {
                try await sleeper.sleep(for: duration)
            } catch {
                return
            }
            guard let self, !Task.isCancelled, self.current?.id == toast.id else { return }
            self.current = nil
        }
    }

    func dismiss() {
        timer?.cancel()
        current = nil
    }

    /// Test seam: returns when the newest timer has finished, so tests await it instead of sleeping.
    /// Production code does not call it.
    func awaitDismissal() async {
        await timer?.value
    }
}

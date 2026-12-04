//
//  ToastPresenterTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: the toast state timing logic. The sleeper is injected, so no test waits on a real clock.
//

import Foundation
import Testing
@testable import ChristmasTracker

@MainActor
@Suite("Toast presenter Tests")
struct ToastPresenterTests {

    private func makeSUT() -> (presenter: ToastPresenter, sleeper: ManualToastSleeper) {
        let sleeper = ManualToastSleeper()
        return (ToastPresenter(sleeper: sleeper), sleeper)
    }

    /// Lets the presenter's timer task run until it has asked the sleeper for `count` sleeps.
    private func waitForSleeps(_ sleeper: ManualToastSleeper, count: Int) async {
        var turns = 0
        while await sleeper.requestCount < count && turns < 10_000 {
            await Task.yield()
            turns += 1
        }
    }

    @Test("The display time is about two seconds")
    func duration() {
        #expect(ToastPresenter.displayDuration == .seconds(2))
    }

    @Test("Nothing shows until a message is shown")
    func startsEmpty() {
        #expect(makeSUT().presenter.current == nil)
    }

    @Test("Showing sets the message, asks the sleeper for two seconds, and the toast goes when the time passes")
    func showAndDismiss() async {
        let (presenter, sleeper) = makeSUT()
        presenter.show("Purchase recorded")
        #expect(presenter.current?.message == "Purchase recorded")
        await waitForSleeps(sleeper, count: 1)
        #expect(await sleeper.requested == [.seconds(2)])
        #expect(presenter.current != nil)
        await sleeper.advance()
        await presenter.awaitDismissal()
        #expect(presenter.current == nil)
    }

    @Test("A second message replaces the first and restarts the timer; the first timer does not dismiss it")
    func replaceRestartsTimer() async {
        let (presenter, sleeper) = makeSUT()
        presenter.show("First")
        await waitForSleeps(sleeper, count: 1)
        presenter.show("Second")
        await waitForSleeps(sleeper, count: 2)
        #expect(presenter.current?.message == "Second")
        await sleeper.advance()
        await presenter.awaitDismissal()
        #expect(presenter.current == nil)
        #expect(await sleeper.requested == [.seconds(2), .seconds(2)])
    }

    @Test("A stale timer finishing late never clears a newer toast")
    func staleTimerKeepsNewToast() async {
        let (presenter, sleeper) = makeSUT()
        presenter.show("First")
        await waitForSleeps(sleeper, count: 1)
        presenter.show("Second")
        await Task.yield()
        #expect(presenter.current?.message == "Second")
        await waitForSleeps(sleeper, count: 2)
        #expect(presenter.current?.message == "Second")
    }

    @Test("A sleeper that ignores cancellation: the first timer ending does not dismiss the second toast")
    func staleTimerFromUncancellableSleeper() async {
        let sleeper = UncancellableToastSleeper()
        let presenter = ToastPresenter(sleeper: sleeper)
        presenter.show("A")
        var turns = 0
        while await sleeper.requestCount < 1 && turns < 10_000 { await Task.yield(); turns += 1 }
        presenter.show("B")
        while await sleeper.requestCount < 2 && turns < 20_000 { await Task.yield(); turns += 1 }
        await sleeper.finishOldest()
        for _ in 0..<50 { await Task.yield() }
        #expect(presenter.current?.message == "B")
        await sleeper.finishAll()
        await presenter.awaitDismissal()
        #expect(presenter.current == nil)
    }

    @Test("Dismiss clears the toast at once")
    func manualDismiss() async {
        let (presenter, sleeper) = makeSUT()
        presenter.show("Done")
        await waitForSleeps(sleeper, count: 1)
        presenter.dismiss()
        #expect(presenter.current == nil)
        await presenter.awaitDismissal()
        #expect(presenter.current == nil)
    }

    @Test("The same words shown twice get different ids, so the announcement fires again")
    func distinctIDs() {
        let (presenter, _) = makeSUT()
        presenter.show("Purchase recorded")
        let first = presenter.current?.id
        presenter.show("Purchase recorded")
        #expect(first != nil)
        #expect(presenter.current?.id != first)
    }

    @Test("Blank messages are ignored")
    func blank() {
        let (presenter, _) = makeSUT()
        presenter.show("   ")
        #expect(presenter.current == nil)
        presenter.show("")
        #expect(presenter.current == nil)
    }

    @Test("The announcement is the message")
    func announcement() {
        let (presenter, _) = makeSUT()
        presenter.show("Purchase recorded")
        #expect(presenter.current?.announcement == "Purchase recorded")
    }

    @Test("Reduce Motion swaps the slide for a brief fade; it does not remove the animation")
    func motion() {
        #expect(ToastMotion.transition(reduceMotion: true) == .fade)
        #expect(ToastMotion.transition(reduceMotion: false) == .slideAndFade)
        #expect(ToastMotion.animation(reduceMotion: true) == .briefFade)
        #expect(ToastMotion.animation(reduceMotion: false) == .standard)
        #expect(ToastMotion.briefFadeDuration > 0 && ToastMotion.briefFadeDuration <= 0.3)
    }

    @Test("The toast is the text colour inverted: words in the page background colour on a text colour fill")
    func colours() {
        #expect(ToastStyle.fillPair == ThemeColorPair(token: .textPrimary))
        #expect(ToastStyle.labelPair == ThemeColorPair(token: .backgroundPrimary))
        #expect(ToastStyle.icon == AppIcons.check)
    }
}

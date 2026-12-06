//
//  UITestPersonHueSeedTests.swift
//  ChristmasTrackerTests
//
//  POLISH6-3 (F13): UI-test and screenshot launches seed a fixed person-to-hue mapping after the launch
//  reset, so frames do not depend on first-seen order. Production never seeds. Persistence and wrap rules
//  of the assigner itself are covered by PersistedPersonHueAssignerTests (persistsAcrossInstances,
//  assignmentInOrder, wraps).
//
//  Contract used here:
//    enum UITestPersonHueSeed { static let people: [String]; static var storedMapping: [String: String];
//                               static func apply(to defaults: UserDefaults) }
//    extension UITestLaunchOptions { func seedPersonHuesIfRequested(into defaults: UserDefaults) }
//  Rule: people[n] gets PersonHue.assignmentOrder[n % 8]; an id not in the seed takes the next free slot
//  by the assigner's existing rule (slot = saved mapping count % 8), so new ids continue from people.count.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("UI test person hue seed Tests")
struct UITestPersonHueSeedTests {

    private let order = PersonHue.assignmentOrder

    private func resetThenSeed(_ defaults: UserDefaults) async {
        let options = UITestLaunchOptions.parse(arguments: ["-uiTestResetState"], isProductionEnvironment: false)
        await LiveLaunchStateResetter(keychainWiper: MockKeychainWiper(), cache: NetworkCache(), defaults: defaults)
            .resetAll()
        options.seedPersonHuesIfRequested(into: defaults)
    }

    @Test("the seed lists each person once and covers the mock people the screenshots show")
    func seedContents() {
        let people = UITestPersonHueSeed.people
        #expect(Set(people).count == people.count)
        let expected: [String] = [
            MockListData.child.id, MockListData.otherPerson.id, MockListData.otherOwner.id,
            MockListData.currentUser.id, MockListData.signedInUserID, "mock-user-riley", "mock-user-casey"
        ]
        for id in expected { #expect(people.contains(id), "\(id)") }
    }

    @Test("after the reset the seeded ids have their seeded hues, whatever the lookup order")
    func seededHuesIndependentOfOrder() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        await resetThenSeed(isolated.defaults)
        let sut = PersistedPersonHueAssigner(defaults: isolated.defaults)
        let people = UITestPersonHueSeed.people
        for (index, id) in people.enumerated().reversed() {
            #expect(sut.hue(forPersonID: id) == order[index % order.count], "\(id)")
        }
    }

    @Test("an id outside the seed takes the next free slot, counting on from the seed size")
    func unseededIDContinues() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        await resetThenSeed(isolated.defaults)
        let sut = PersistedPersonHueAssigner(defaults: isolated.defaults)
        let count = UITestPersonHueSeed.people.count
        #expect(sut.hue(forPersonID: "not-in-the-seed") == order[count % order.count])
        #expect(sut.hue(forPersonID: "another-unseeded") == order[(count + 1) % order.count])
        #expect(sut.hue(forPersonID: "not-in-the-seed") == order[count % order.count])
    }

    @Test("the seed replaces what the reset cleared and leaves unrelated keys alone")
    func seedAfterReset() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let stale = PersistedPersonHueAssigner(defaults: isolated.defaults)
        _ = stale.hue(forPersonID: "stale-person")
        isolated.defaults.set("keep", forKey: "unrelated.key")
        await resetThenSeed(isolated.defaults)
        let mapping = isolated.defaults.dictionary(forKey: PersistedPersonHueAssigner.storageKey) as? [String: String]
        #expect(mapping?["stale-person"] == nil)
        #expect(mapping?.count == UITestPersonHueSeed.people.count)
        #expect(isolated.defaults.string(forKey: "unrelated.key") == "keep")
    }

    @Test("without -uiTestResetState nothing is seeded")
    func noSeedWithoutReset() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        UITestLaunchOptions.none.seedPersonHuesIfRequested(into: isolated.defaults)
        let other = UITestLaunchOptions.parse(arguments: ["-uiTestAnimationsOff"], isProductionEnvironment: false)
        other.seedPersonHuesIfRequested(into: isolated.defaults)
        #expect(isolated.defaults.object(forKey: PersistedPersonHueAssigner.storageKey) == nil)
    }

    @Test("in production the flag is ignored and nothing is seeded")
    func productionNeverSeeds() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let options = UITestLaunchOptions.parse(arguments: ["-uiTestResetState"], isProductionEnvironment: true)
        options.seedPersonHuesIfRequested(into: isolated.defaults)
        #expect(isolated.defaults.object(forKey: PersistedPersonHueAssigner.storageKey) == nil)
    }

    // MARK: - Source scan

    private func source(_ relative: String, file: String = #filePath) throws -> String {
        var directory = URL(fileURLWithPath: file).standardizedFileURL.deletingLastPathComponent()
        while directory.pathComponents.count > 1, directory.lastPathComponent != "ChristmasTrackerTests" {
            directory = directory.deletingLastPathComponent()
        }
        let url = directory.deletingLastPathComponent().appendingPathComponent("ChristmasTracker/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func codeLines(_ text: String) -> [String] {
        text.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
    }

    @Test("the app reaches the seed only through the guarded launch option, and production code never names the seed")
    func seedNotReachableFromProduction() throws {
        // The app calls the options method (a no-op for `.none`, which is all `parse` returns in production).
        let app = codeLines(try source("ChristmasTrackerApp.swift"))
        #expect(app.contains { $0.contains("seedPersonHuesIfRequested") })
        #expect(!app.contains { $0.contains("UITestPersonHueSeed") })

        // The method itself is guarded by resetState, and only the options type calls the seed.
        let options = try source("App/UITestSupport/UITestPersonHueSeed.swift")
        let lines = codeLines(options).map { $0.trimmingCharacters(in: .whitespaces) }
        let methodIndex = try #require(lines.firstIndex { $0.contains("func seedPersonHuesIfRequested") })
        #expect(lines[methodIndex + 1].hasPrefix("guard resetState"))

        // No file outside App/UITestSupport names the seed type.
        let root = URL(fileURLWithPath: #filePath).standardizedFileURL
        var dir = root.deletingLastPathComponent()
        while dir.pathComponents.count > 1, dir.lastPathComponent != "ChristmasTrackerTests" { dir = dir.deletingLastPathComponent() }
        let appRoot = dir.deletingLastPathComponent().appendingPathComponent("ChristmasTracker")
        let enumerator = FileManager.default.enumerator(at: appRoot, includingPropertiesForKeys: nil)
        var offenders: [String] = []
        while let url = enumerator?.nextObject() as? URL {
            if url.pathExtension != "swift" || url.path.contains("/App/UITestSupport/") { continue }
            let text = try String(contentsOf: url, encoding: .utf8)
            if codeLines(text).contains(where: { $0.contains("UITestPersonHueSeed") }) { offenders.append(url.lastPathComponent) }
        }
        #expect(offenders.isEmpty, "\(offenders)")
    }
}

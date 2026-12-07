//
//  AddItemFormStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 sections 5.1, 5.2, 7.2, 8; FRM-12, FRM-18, FRM-19): the pure state behind the Add item form.
//  Action bar labels in the order of 7.2, field errors and when they may show, the first field to focus after a tap
//  on the dimmed button, the dirty rule for the discard prompt, and the create request.
//
//  Error strings: the shipped text is pinned wherever one exists (link, image link, and the single shipped price
//  message). Name, description and the "too long" lines have no shipped text, so spec 5.2 is pinned. The report lists
//  the spec 5.2 text next to each shipped one that differs.
//
//  Assumed interface (Gate 1 leaves the names open):
//    ItemFormField: Hashable, Sendable, CaseIterable   { name, description, url, imageUrl, price }  (form order)
//    AddItemFormState(capabilities: ListCapabilities, recipientName: String, locale: Locale = .current)
//      vars name, description, url, imageUrl, priceText: String ("" at the start); quantity: Int (1); priority: Int (5)
//      .priorityBand: PriorityBand            the band of `priority`
//      mutating selectPriority(_ band: PriorityBand)
//      .actionBar: FormActionBarState         readyLabel from the flags, busyLabel "Adding item…"
//      .error(for: ItemFormField) -> String?  the error regardless of timing
//      .shownError(for:timing: FormErrorTiming<ItemFormField>) -> String?
//      .firstFieldWithError: ItemFormField?
//      .isDirty: Bool                         something differs from the empty form
//      .makeInput() -> CreateItemInput?       nil while the action bar is dimmed
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("AddItemFormState")
struct AddItemFormStateTests {

    private func makeSUT(
        capabilities: ListCapabilities = ItemFormFixtures.seesEverything,
        name: String = "",
        description: String = "",
        url: String = "",
        imageUrl: String = "",
        price: String = ""
    ) -> AddItemFormState {
        var sut = AddItemFormState(capabilities: capabilities, recipientName: "Dana", locale: ItemFormFixtures.usLocale)
        sut.name = name
        sut.description = description
        sut.url = url
        sut.imageUrl = imageUrl
        sut.priceText = price
        return sut
    }

    /// A form that is valid with the minimum: a name and a description.
    private func makeValid(
        capabilities: ListCapabilities = ItemFormFixtures.seesEverything,
        url: String = "",
        imageUrl: String = "",
        price: String = ""
    ) -> AddItemFormState {
        makeSUT(
            capabilities: capabilities, name: "Fake Gift", description: "A fake description",
            url: url, imageUrl: imageUrl, price: price
        )
    }

    // MARK: Defaults

    @Test("A new form is empty, one wanted, and starts on the shipped default priority 5, which is Medium")
    func defaults() {
        let sut = makeSUT()
        #expect(sut.name == "" && sut.description == "" && sut.url == "" && sut.imageUrl == "" && sut.priceText == "")
        #expect(sut.quantity == 1)
        #expect(sut.priority == 5)
        #expect(sut.priorityBand == .medium)
        #expect(!sut.isDirty)
    }

    // MARK: Action bar (7.2 order)

    @Test("Ready label is Add item, busy label is Adding item…")
    func readyAndBusy() {
        let sut = makeValid()
        #expect(sut.actionBar.label(isBusy: false) == "Add item")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .submit)
        #expect(sut.actionBar.label(isBusy: true) == "Adding item…")
        #expect(sut.actionBar.tap(isBusy: true) == .ignore)
    }

    @Test("An empty form reads Add a name; a name alone reads Add a description")
    func nameThenDescription() {
        #expect(makeSUT().actionBar.label(isBusy: false) == "Add a name")
        #expect(makeSUT().actionBar.tap(isBusy: false) == .revealErrors)
        #expect(makeSUT(name: "Fake Gift").actionBar.label(isBusy: false) == "Add a description")
        #expect(makeSUT(description: "A fake description").actionBar.label(isBusy: false) == "Add a name")
    }

    @Test("A blank name or description counts as empty", arguments: ["", " ", "\n\t "])
    func blankIsEmpty(blank: String) {
        #expect(makeSUT(name: blank, description: "A fake description").actionBar.label(isBusy: false) == "Add a name")
        #expect(makeSUT(name: "Fake Gift", description: blank).actionBar.label(isBusy: false) == "Add a description")
    }

    @Test("A link that is not http or https reads Fix the link", arguments: ["ftp://x", "example.com", "https://a b.com", "https://user:pw@example.com"])
    func badLinkReadsFixTheLink(url: String) {
        let sut = makeSUT(name: "Fake Gift", description: "A fake description", url: url)
        #expect(sut.actionBar.label(isBusy: false) == "Fix the link")
        #expect(sut.actionBar.isDimmed(isBusy: false))
    }

    @Test("An image link that is not https also reads Fix the link")
    func badImageLinkReadsFixTheLink() {
        let sut = makeSUT(name: "Fake Gift", description: "A fake description", imageUrl: "http://x")
        #expect(sut.actionBar.label(isBusy: false) == "Fix the link")
    }

    @Test("A bad price reads Fix the price", arguments: ["abc", "12.345", "1000000", "-1", "1,5", "$5"])
    func badPriceReadsFixThePrice(price: String) {
        let sut = makeSUT(name: "Fake Gift", description: "A fake description", price: price)
        #expect(sut.actionBar.label(isBusy: false) == "Fix the price")
    }

    @Test("A name over 200 or a description over 2000 reads Shorten the text")
    func tooLongReadsShortenTheText() {
        #expect(makeSUT(name: ItemFormFixtures.text(201), description: "A fake description")
            .actionBar.label(isBusy: false) == "Shorten the text")
        #expect(makeSUT(name: "Fake Gift", description: ItemFormFixtures.text(2001))
            .actionBar.label(isBusy: false) == "Shorten the text")
    }

    @Test("The first check that applies wins, in the order of 7.2")
    func checkOrder() {
        // empty name beats everything else
        #expect(makeSUT(description: ItemFormFixtures.text(2001), url: "ftp://x", price: "abc")
            .actionBar.label(isBusy: false) == "Add a name")
        // empty description beats link, price and length
        #expect(makeSUT(name: ItemFormFixtures.text(201), url: "ftp://x", price: "abc")
            .actionBar.label(isBusy: false) == "Add a description")
        // link beats price and length
        #expect(makeSUT(name: ItemFormFixtures.text(201), description: "A fake description", url: "ftp://x", price: "abc")
            .actionBar.label(isBusy: false) == "Fix the link")
        // price beats length
        #expect(makeSUT(name: ItemFormFixtures.text(201), description: "A fake description", price: "abc")
            .actionBar.label(isBusy: false) == "Fix the price")
    }

    @Test("Ready labels follow the flags: Add item, Add surprise gift")
    func readyLabelsFollowTheFlags() {
        #expect(makeValid(capabilities: ItemFormFixtures.seesEverything).actionBar.label(isBusy: false) == "Add item")
        #expect(makeValid(capabilities: ItemFormFixtures.ownList).actionBar.label(isBusy: false) == "Add item")
        #expect(makeValid(capabilities: ItemFormFixtures.surpriseOnly).actionBar.label(isBusy: false) == "Add surprise gift")
    }

    // MARK: Fields and limits

    @Test("Name boundaries: 1 and 200 characters pass, 201 fails")
    func nameBoundaries() {
        #expect(makeSUT(name: "a", description: "d").error(for: .name) == nil)
        #expect(makeSUT(name: ItemFormFixtures.text(200), description: "d").error(for: .name) == nil)
        #expect(makeSUT(name: ItemFormFixtures.text(201), description: "d").error(for: .name) != nil)
    }

    @Test("Description boundaries: 1 and 2000 characters pass, 2001 fails")
    func descriptionBoundaries() {
        #expect(makeSUT(name: "n", description: "d").error(for: .description) == nil)
        #expect(makeSUT(name: "n", description: ItemFormFixtures.text(2000)).error(for: .description) == nil)
        #expect(makeSUT(name: "n", description: ItemFormFixtures.text(2001)).error(for: .description) != nil)
    }

    @Test("Link: http and https with a host pass; 2048 passes and 2049 fails", arguments: [
        ("", true), ("http://example.com", true), ("https://example.com/a?b=1", true), ("HTTPS://EXAMPLE.COM", true),
        ("ftp://x", false), ("example.com", false), ("https://", false), ("https://a b.com", false),
        ("https://user@example.com", false), ("https://user:pw@example.com", false)
    ])
    func linkRules(url: String, valid: Bool) {
        #expect((makeValid(url: url).error(for: .url) == nil) == valid)
    }

    @Test("Link length boundary")
    func linkLengthBoundary() {
        #expect(makeValid(url: ItemFormFixtures.link(ofLength: 2048)).error(for: .url) == nil)
        #expect(makeValid(url: ItemFormFixtures.link(ofLength: 2049)).error(for: .url) != nil)
    }

    @Test("Image link: https only", arguments: [
        ("", true), ("https://example.com/a.png", true), ("http://x", false), ("ftp://x", false), ("https://a b.com", false)
    ])
    func imageLinkRules(imageUrl: String, valid: Bool) {
        #expect((makeValid(imageUrl: imageUrl).error(for: .imageUrl) == nil) == valid)
    }

    @Test("Price boundaries: empty, 0, 0.5, 24.99, 999999.99 pass; a third decimal, 1000000, text and a sign fail", arguments: [
        ("", true), ("0", true), ("0.5", true), ("24", true), ("24.99", true), ("999999.99", true),
        ("12.345", false), ("999999.995", false), ("1000000", false), ("1000000.00", false),
        ("abc", false), ("-1", false), ("1e3", false), ("1,000", false), ("$5", false)
    ])
    func priceRules(price: String, valid: Bool) {
        #expect((makeValid(price: price).error(for: .price) == nil) == valid)
    }

    @Test("The quantity stepper has no invalid value, and the request refuses one outside 1 to 999")
    func quantityLimits() {
        var sut = makeValid()
        sut.quantity = 999
        #expect(sut.makeInput()?.quantityRequested == 999)
        sut.quantity = 0
        #expect(sut.makeInput() == nil)
        sut.quantity = 1000
        #expect(sut.makeInput() == nil)
    }

    // MARK: Error text

    @Test("Link and image link use the shipped text")
    func shippedLinkText() {
        #expect(makeValid(url: "ftp://x").error(for: .url) == "Enter a web address that starts with http:// or https://.")
        #expect(makeValid(imageUrl: "http://x").error(for: .imageUrl) == "The image address must start with https://.")
    }

    @Test("Name and description use the spec text (no shipped text exists), and their limits name the number")
    func nameAndDescriptionText() {
        #expect(makeSUT(description: "d").error(for: .name) == "Add a name for the item.")
        #expect(makeSUT(name: ItemFormFixtures.text(201), description: "d").error(for: .name)
            == "Names can be up to 200 characters.")
        #expect(makeSUT(name: "n").error(for: .description) == "Add a short description so people know what to look for.")
        #expect(makeSUT(name: "n", description: ItemFormFixtures.text(2001)).error(for: .description)
            == "Descriptions can be up to 2000 characters.")
    }

    @Test("A bad price uses the one shipped price text, for not a number, too many decimals and too large alike",
          arguments: ["abc", "12.345", "1000000"])
    func shippedPriceText(price: String) {
        #expect(makeValid(price: price).error(for: .price) == "Enter a price from 0 to 999,999.99 with at most two decimals.")
    }

    @Test("A good form has no error on any field")
    func noErrors() {
        let sut = makeSUT(
            name: "Fake Gift", description: "A fake description", url: "https://example.com/lamp",
            imageUrl: "https://example.com/lamp.png", price: "24.99"
        )
        for field in ItemFormField.allCases { #expect(sut.error(for: field) == nil, "\(field)") }
        #expect(sut.firstFieldWithError == nil)
    }

    // MARK: Timing (D3)

    @Test("An error never shows before a blur or a tap on the dimmed button")
    func neverBeforeBlur() {
        let sut = makeSUT()
        let timing = FormErrorTiming<ItemFormField>()
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        #expect(sut.shownError(for: .description, timing: timing) == nil)
    }

    @Test("An error shows after the field loses focus, and only for that field")
    func afterBlur() {
        let sut = makeSUT()
        var timing = FormErrorTiming<ItemFormField>()
        timing.blur(.name)
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the item.")
        #expect(sut.shownError(for: .description, timing: timing) == nil)
    }

    @Test("An error does not show while the person is typing in the field, even after an earlier blur")
    func notWhileTyping() {
        let sut = makeSUT(name: ItemFormFixtures.text(201))
        var timing = FormErrorTiming<ItemFormField>()
        timing.blur(.name)
        timing.focus(.name)
        timing.edited(.name)
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        timing.blur(.name)
        #expect(sut.shownError(for: .name, timing: timing) == "Names can be up to 200 characters.")
    }

    @Test("A tap on the dimmed button reveals every error at once")
    func revealAll() {
        let sut = makeSUT(url: "ftp://x", imageUrl: "http://x", price: "abc")
        var timing = FormErrorTiming<ItemFormField>()
        timing.revealAll()
        for field in ItemFormField.allCases {
            #expect(sut.shownError(for: field, timing: timing) != nil, "\(field)")
        }
    }

    @Test("Typing a valid value hides the error, and a field without a problem never shows one")
    func validFieldShowsNothing() {
        let sut = makeValid()
        var timing = FormErrorTiming<ItemFormField>()
        timing.revealAll()
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        #expect(sut.shownError(for: .price, timing: timing) == nil)
    }

    @Test("The field to focus after a dimmed tap is the first with an error, in form order")
    func firstFieldToFocus() {
        #expect(makeSUT().firstFieldWithError == .name)
        #expect(makeSUT(name: "n").firstFieldWithError == .description)
        #expect(makeSUT(name: "n", description: "d", url: "ftp://x", imageUrl: "http://x", price: "abc").firstFieldWithError == .url)
        #expect(makeSUT(name: "n", description: "d", imageUrl: "http://x", price: "abc").firstFieldWithError == .imageUrl)
        #expect(makeSUT(name: "n", description: "d", price: "abc").firstFieldWithError == .price)
        #expect(makeSUT(name: "n", description: "d").firstFieldWithError == nil)
    }

    // MARK: Dirty (7.4)

    @Test("A form is dirty once any field or the quantity or the priority differs from the new form")
    func dirty() {
        #expect(!makeSUT().isDirty)
        #expect(makeSUT(name: "x").isDirty)
        #expect(makeSUT(description: "x").isDirty)
        #expect(makeSUT(url: "https://example.com").isDirty)
        #expect(makeSUT(imageUrl: "https://example.com/a.png").isDirty)
        #expect(makeSUT(price: "1").isDirty)
        var quantity = makeSUT()
        quantity.quantity = 2
        #expect(quantity.isDirty)
        var priority = makeSUT()
        priority.selectPriority(.low)
        #expect(priority.isDirty)
    }

    @Test("Typing and then deleting again leaves the form clean")
    func dirtyIsADifference() {
        var sut = makeSUT()
        sut.name = "x"
        sut.name = ""
        #expect(!sut.isDirty)
    }

    // MARK: Request

    @Test("The request is trimmed, empty optionals are nil, the price is a Decimal, the default priority is 5")
    func request() throws {
        let sut = makeSUT(
            name: "  Fake Gift  ", description: " A fake description\n", url: "  https://example.com/lamp ",
            imageUrl: " https://example.com/lamp.png ", price: " 19.99 "
        )
        let input = try #require(sut.makeInput())
        #expect(input == CreateItemInput(
            name: "Fake Gift", description: "A fake description", url: "https://example.com/lamp",
            imageUrl: "https://example.com/lamp.png", expectedUnitPrice: ItemFixtures.decimal("19.99"),
            quantityRequested: 1, priority: 5
        ))
    }

    @Test("A minimum form sends no link, image link or price")
    func minimumRequest() throws {
        let input = try #require(makeValid().makeInput())
        #expect(input.url == nil && input.imageUrl == nil && input.expectedUnitPrice == nil)
    }

    @Test("The price keeps its exact decimal value, never a binary approximation", arguments: ["0.1", "0.3", "19.99", "999999.99"])
    func priceIsDecimal(price: String) throws {
        let input = try #require(makeValid(price: price).makeInput())
        #expect(input.expectedUnitPrice == ItemFixtures.decimal(price))
    }

    @Test("The request is nil while the action bar is dimmed", arguments: [
        ("", "d", "", "", ""), ("n", "", "", "", ""), ("n", "d", "ftp://x", "", ""), ("n", "d", "", "http://x", ""),
        ("n", "d", "", "", "abc")
    ])
    func noRequestWhileDimmed(name: String, description: String, url: String, imageUrl: String, price: String) {
        let sut = makeSUT(name: name, description: description, url: url, imageUrl: imageUrl, price: price)
        #expect(sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.makeInput() == nil)
    }

    @Test("The request has no offList field, even for a surprise")
    func noOffListField() throws {
        let input = try #require(makeValid(capabilities: ItemFormFixtures.surpriseOnly).makeInput())
        let fields = Mirror(reflecting: input).children.compactMap(\.label)
        #expect(fields.sorted() == ["description", "expectedUnitPrice", "imageUrl", "name", "priority", "quantityRequested", "url"])
        let other = try #require(makeValid(capabilities: ItemFormFixtures.seesEverything).makeInput())
        #expect(input == other)
    }

    @Test("After a failed create the fields are kept and a retry builds the same request (FRM-17)")
    func retryBuildsTheSameRequest() throws {
        let sut = makeSUT(name: "Fake Gift", description: "A fake description", price: "19.99")
        let first = try #require(sut.makeInput())
        // The form is not touched between the failure and the retry: nothing is cleared, nothing changes.
        let second = try #require(sut.makeInput())
        #expect(first == second)
        #expect(sut.name == "Fake Gift" && sut.description == "A fake description" && sut.priceText == "19.99")
    }

    // MARK: Priority on Add

    @Test("Choosing a word sets its representative number; Medium on the default changes nothing")
    func addPriority() throws {
        var sut = makeValid()
        sut.selectPriority(.medium)
        #expect(sut.priority == 5)
        sut.selectPriority(.low)
        #expect(sut.priority == 8 && sut.priorityBand == .low)
        #expect(try #require(sut.makeInput()).priority == 8)
        sut.selectPriority(.high)
        #expect(sut.priority == 2 && sut.priorityBand == .high)
        #expect(try #require(sut.makeInput()).priority == 2)
        sut.selectPriority(.medium)
        #expect(sut.priority == 5 && sut.priorityBand == .medium)
    }

    @Test("Tapping the band that is already selected changes nothing and does not make the form dirty")
    func tappingTheSelectedBand() {
        var sut = makeSUT()
        sut.selectPriority(.medium)
        #expect(sut.priority == 5)
        #expect(!sut.isDirty)
    }
}

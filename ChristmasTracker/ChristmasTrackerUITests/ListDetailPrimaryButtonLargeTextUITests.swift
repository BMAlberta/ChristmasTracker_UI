//
//  ListDetailPrimaryButtonLargeTextUITests.swift
//  ChristmasTrackerUITests
//
//  POLISH5-3 (R11, mock lane; run per class with `--only ListDetailPrimaryButtonLargeTextUITests`): at accessibility 5
//  the shared primary button (Record purchase on the quick sheet) grows with its label. The label sits inside the
//  button with at least 12pt above and below (the style asks 14pt of padding).
//
//  A SwiftUI Button is one accessibility element: its label has no frame of its own (measured: the button has no
//  descendants). The label's frame is therefore read from the element's screenshot: the first and last pixel rows
//  that differ from the button fill, scanned across the middle half of the width (clear of the capsule's curves).
//

import UIKit
import XCTest

final class ListDetailPrimaryButtonLargeTextUITests: ListDetailUITestCase {

    private let openItem = "mock-item-child-3"

    /// The glyph pixels sit about 13pt inside the label's own frame at accessibility 5 (line leading), measured with
    /// no padding at all (13.0 top, 12.7 bottom). 12pt of label-frame inset (the brief) is therefore 25pt of glyph
    /// inset; 24pt keeps a pixel of tolerance and still fails without the style's 14pt (measured 27 with it).
    private static let minimumGlyphInset: CGFloat = 24

    @MainActor
    func testPOLISH5_3_accessibility5_primaryButtonLabelIsInsetFromTheButtonEdges() throws {
        let (_, detail) = openList("mock-list-child", dynamicType: "accessibility5")
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 20), "the item rows did not appear")
        let sheet = openBuySheet(detail, item: openItem)
        if !sheet.submit.isHittable {
            XCTAssertTrue(scrollUntilHittable(sheet.submit, in: detail.app, maxSwipes: 4), "buy.submit is not reachable")
        }
        Thread.sleep(forTimeInterval: 1.5)   // let the scroll settle before the screenshot
        let image = try XCTUnwrap(sheet.submit.screenshot().image.cgImage, "no button image")
        let rows = try XCTUnwrap(Self.labelRows(in: image), "no label pixels found in the button")
        let scale = sheet.submit.screenshot().image.scale
        let top = CGFloat(rows.first) / scale
        let bottom = CGFloat(image.height - 1 - rows.last) / scale
        let summary = "POLISH5-3 button \(image.width)x\(image.height)px scale \(scale) label top \(top)pt bottom \(bottom)pt"
        NSLog("%@", summary)
        XCTContext.runActivity(named: summary) { _ in }
        XCTAssertGreaterThanOrEqual(top, Self.minimumGlyphInset, "label starts \(top)pt below the top of the button")
        XCTAssertGreaterThanOrEqual(bottom, Self.minimumGlyphInset, "label ends \(bottom)pt above the bottom of the button")
    }

    /// The first and last pixel rows whose middle-half pixels differ from the fill (sampled just inside the top edge), or nil when there are none.
    private static func labelRows(in image: CGImage) -> (first: Int, last: Int)? {
        let width = image.width, height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let edge = 6   // skip the anti-aliased capsule edge
        let fillOffset = (edge * width + width / 2) * 4
        let fill = Array(data[fillOffset..<fillOffset + 3])
        func differs(_ x: Int, _ y: Int) -> Bool {
            let offset = (y * width + x) * 4
            return (0..<3).contains { abs(Int(data[offset + $0]) - Int(fill[$0])) > 40 }
        }
        func rowHasLabel(_ y: Int) -> Bool {
            (width / 4..<(width * 3 / 4)).contains { differs($0, y) }
        }
        guard let first = (edge..<(height - edge)).first(where: rowHasLabel),
              let last = (edge..<(height - edge)).last(where: rowHasLabel) else { return nil }
        return (first, last)
    }
}

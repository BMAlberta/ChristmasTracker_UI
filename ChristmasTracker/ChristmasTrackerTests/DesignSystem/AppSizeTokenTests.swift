//
//  AppSizeTokenTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: new radius and size tokens (additions only). Existing tokens keep their values.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("AppRadius and AppSize Tests")
struct AppSizeTokenTests {

    @Test("Radii follow design language section 4")
    func radii() {
        #expect(AppRadius.header == 32)
        #expect(AppRadius.sheet == 28)
        #expect(AppRadius.card == 20)
        #expect(AppRadius.button == 18)
        #expect(AppRadius.cell == 14)
        #expect(AppRadius.tile == 13)
        #expect(AppRadius.avatar == 14)
        #expect(AppRadius.pill == 8)
        #expect(AppRadius.tag == 10)
    }

    @Test("The list detail header avatar stops at 72pt, above the default 40pt tile (POLISH7-1)")
    func headerAvatarCap() {
        #expect(AppSize.headerAvatarMax == 72)
        #expect(AppSize.headerAvatarMax > AppSize.avatar)
    }

    @Test("Sizes follow the spec")
    func sizes() {
        #expect(AppSize.minTarget == 44)
        #expect(AppSize.minRowHeight == 64)
        #expect(AppSize.avatar == 40)
        #expect(AppSize.tagHeight == 24)
    }

    @Test("Section label top padding is 20")
    func sectionTop() {
        #expect(AppSpacing.sectionTop == 20)
    }

    @Test("Existing tokens are unchanged: card radius 12 and the spacing scale")
    func existingUnchanged() {
        #expect(AppCardStyle.cornerRadius == 12)
        #expect(AppCardStyle.padding == 12)
        #expect(AppSpacing.xs == 4)
        #expect(AppSpacing.sm == 8)
        #expect(AppSpacing.md == 12)
        #expect(AppSpacing.lg == 16)
        #expect(AppSpacing.xl == 24)
        #expect(AppSpacing.xxl == 32)
        #expect(AppSpacing.xxxl == 48)
    }
}

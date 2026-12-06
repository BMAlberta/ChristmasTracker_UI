//
//  TagTileColors.swift
//  ChristmasTracker
//
//  POLISH5-3 (Q4): the colours of a Dashboard Rows tile when a tag's icon replaces the initial. The tile takes the
//  tag's tone, not the person's hue (hues are identity, tones are status; design language 3.2). Warn: the gold tag
//  fill with a dark icon (gold is never an icon colour on a light surface). Alert: the cranberry tint with a
//  cranberry icon. Tones without a status colour have no mapping and keep the person hue.
//

nonisolated struct TagTileColors: Equatable, Sendable {
    let fillPair: ThemeColorPair
    let iconPair: ThemeColorPair

    init?(tone: TagTone) {
        switch tone {
        case .warn:
            self.init(fillPair: tone.fillPair, iconPair: ThemeColorPair(token: .textPrimary))
        case .alert:
            self.init(fillPair: tone.fillPair, iconPair: ThemeColorPair(token: .accent))
        case .quiet, .calm, .neutral:
            return nil
        }
    }

    private init(fillPair: ThemeColorPair, iconPair: ThemeColorPair) {
        self.fillPair = fillPair
        self.iconPair = iconPair
    }
}

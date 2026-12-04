//
//  DestructiveFillLabel.swift
//  ChristmasTracker
//
//  LST1-7: the label color on the cranberry fill of the destructive confirmation sheet's confirm button, per
//  mode, taken from the status label table so the pair stays contrast-tested in one place. Lives under
//  DesignSystem/Colors because it names the accent token, which the surface scans only allow in that folder.
//

nonisolated enum DestructiveFillLabelTable {
    static func label(mode: ThemeMode) -> ThemeLabel {
        ThemeStatusLabelTable.label(onFill: .accent, mode: mode)
    }
}

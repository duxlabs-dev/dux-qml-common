import QtQuick
import qs.DCommon.Common

QtObject {
    readonly property real densityStepS: Style.densityLevel * Style.spacingXS
    readonly property real densityStepM: Style.densityLevel * Style.spacingS

    readonly property real contentMaxWidth: 920
    // Comfortable page padding, for sizes that must not follow density
    readonly property real basePagePaddingV: Style.spacingXL + Style.spacingS
    readonly property real pagePaddingV: basePagePaddingV + densityStepM
    // Scroll containers clip at their bounds, so pages grow by this and inset their content to let focus rings bleed
    readonly property real focusGutter: Style.focusRingOffset + Style.focusRingWidth
    readonly property real cardGap: Style.spacingL + densityStepS

    readonly property real rowPaddingH: Style.spacingL + Style.spacingXS + densityStepS
    readonly property real rowPaddingV: Style.spacingL + densityStepS
    readonly property real rowMinHeight: Math.max(Style.listItemHeight + densityStepM, Style.buttonHeightS + Style.spacingXS)
    readonly property real rowMinHeightTwoLine: Style.listItemTwoLineHeight + densityStepM
    readonly property real rowContentSpacing: Style.spacingL
    readonly property real rowTextMinWidth: 140
    readonly property real sliderButtonBleed: (Style.iconButtonSize - Style.iconSizeMedium) / 2
    readonly property real resetChipPaddingH: Style.spacingM
    readonly property real resetChipPaddingV: Style.spacingXS
    readonly property real heroLeadingSize: Style.avatarSize
    readonly property real sectionLabelTopGap: Math.max(Style.spacingXS, Style.spacingS + densityStepS)
    readonly property real sectionLabelBottomGap: Style.spacingM
    readonly property real buttonGroupCompactThreshold: 200
    readonly property real layoutTileMinWidth: 150
    readonly property real layoutPreviewRatio: 0.4
    readonly property real layoutPreviewSplit: 0.3

    readonly property real sidebarWidth: 336
    readonly property real paneMargin: Style.windowInset
    readonly property real navIconSize: Style.avatarSize
    readonly property bool navIconBadges: !Style.classicStyle
    readonly property real navItemMinHeight: rowMinHeight
    readonly property real sidebarGroupGap: Style.spacingM
    readonly property real searchBarGap: Style.spacingM

    readonly property bool continuousGroups: Style.classicStyle
    readonly property real groupGap: continuousGroups ? 0 : Style.groupedListGap
    readonly property real groupInnerRadius: continuousGroups ? 0 : Style.groupedListInnerRadius
    // Rows share one frame in a continuous group so Layer outline never doubles up between them
    readonly property real groupEdgeWidth: continuousGroups ? 0 : Style.layerOutlineWidth
    readonly property real groupFrameWidth: continuousGroups ? Style.layerOutlineWidth : 0
    readonly property color groupDividerColor: Style.withAlpha(Style.outline, Style.sectionDividerOpacity)

    readonly property real disabledOpacity: 0.38
    readonly property real highlightBlend: 0.2
    readonly property color rowColor: Style.foregroundColor(Style.hostChipSurface, true)
    readonly property color controlSurface: Style.lightSurfaces ? Style.chipSurface : Style.chipSurfaceNested
    readonly property color controlColor: Style.foregroundColor(controlSurface, true)
    readonly property color rowHighlightColor: Style.withAlpha(Style.primary, highlightBlend)

    readonly property int expandDuration: Style.expressiveDurations.expressiveDefaultSpatial
    readonly property int fadeDuration: Style.expressiveDurations.expressiveEffects
}

import QtQuick
import qs.DCommon.Common

DTextField {
    fieldHeight: Style.fieldHeightLarge
    cornerRadius: Style.pillControls ? Style.fullRadius(width, height) : Style.cornerRadiusL
    backgroundColor: Style.chipSurface
    placeholderColor: Style.surfaceTextSecondary
    leftIconName: "search"
    hidePlaceholderOnFocus: false
    showClearButton: true
}

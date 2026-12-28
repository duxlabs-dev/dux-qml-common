pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.DCommon.Common
import qs.DCommon.Widgets

StyledButton {
    id: row

    property string label: ""
    property string subtitle: ""
    property string tooltipText: ""
    property string iconName: ""
    property string glyph: ""
    property bool preferGlyph: false
    property string path: ""
    property string actionIcon: ""
    property string actionTooltip: ""
    property real ringValue: -1
    property bool busy: false
    property bool selected: false
    property bool expandable: false
    property bool expanded: false

    property string dropPath: ""
    property bool springLoad: true

    signal actionTriggered
    signal dropped(var drop)
    signal springLoaded
    signal middleClicked

    readonly property bool iconOnly: width < FileBrowserMetrics.sidebarIconOnlyBelow
    readonly property bool showAction: actionIcon !== "" && !iconOnly && (hovered || actionArea.containsMouse)
    readonly property var look: row.path !== "" && Host.appearance ? Host.appearance.lookup(row.path) : null
    readonly property color contentColor: {
        if (!enabled)
            return Style.onSurface_38;
        return selected ? Style.onSelectedContainer : Style.surfaceText;
    }

    component RevealText: Item {
        id: reveal

        property alias text: content.text
        property alias color: content.color
        property alias font: content.font
        property real shift: 0

        readonly property real overflow: Math.max(0, content.implicitWidth - width)
        readonly property bool active: overflow > 0 && (row.hovered || row.visualFocus) && FileBrowserMetrics.animationsEnabled

        implicitHeight: content.implicitHeight
        clip: true
        onActiveChanged: {
            slide.stop();
            shift = 0;
            if (active)
                slide.start();
        }

        StyledText {
            id: content

            anchors.left: parent.left
            anchors.leftMargin: -reveal.shift
            width: reveal.active ? implicitWidth : reveal.width
            wrapMode: Text.NoWrap
            elide: reveal.active ? Text.ElideNone : Text.ElideMiddle
        }

        SequentialAnimation {
            id: slide

            PauseAnimation {
                duration: FileBrowserMetrics.labelRevealDelay
            }

            NumberAnimation {
                target: reveal
                property: "shift"
                to: reveal.overflow
                duration: reveal.overflow / FileBrowserMetrics.labelRevealSpeed * 1000
            }
        }
    }

    focusPolicy: Qt.TabFocus
    width: parent?.width ?? 0
    implicitHeight: Math.max(FileBrowserMetrics.sidebarRowHeight, labels.implicitHeight + Style.spacingM)
    radius: FileBrowserMetrics.sidebarRowRadius
    color: dropZone.containsDrag ? Style.primaryContainer : selected ? Style.selectedColor(Style.isFloatingWindow(row)) : "transparent"
    Accessible.name: label
    Accessible.description: tooltipText

    FileDropArea {
        id: dropZone

        anchors.fill: parent
        dropPath: row.dropPath
        enabled: row.dropPath !== ""
        springLoad: row.springLoad && !row.selected
        onDropped: drop => row.dropped(drop)
        onSpringLoaded: row.springLoaded()
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onTapped: row.middleClicked()
    }

    StateLayer {
        control: row
        tooltipText: {
            if (actionArea.containsMouse && row.actionTooltip !== "")
                return "";
            return row.iconOnly ? [row.label, row.tooltipText].filter(text => text !== "").join("\n") : row.tooltipText;
        }
        tooltipMultiline: true
        stateColor: row.contentColor
    }

    FocusRing {
        visible: row.visualFocus
        anchors.margins: Style.focusRingWidth / 2
        radius: Math.max(0, row.radius - Style.focusRingWidth / 2)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: FileBrowserMetrics.sidebarRowInset
        anchors.rightMargin: row.iconOnly ? FileBrowserMetrics.sidebarRowInset : Style.spacingM
        spacing: Style.spacingM

        DRingGauge {
            Layout.preferredWidth: FileBrowserMetrics.sidebarIconSize
            Layout.preferredHeight: FileBrowserMetrics.sidebarIconSize
            value: row.ringValue
            strokeWidth: Style.spinnerStrokeWidth
            ringColor: row.ringValue >= FileBrowserMetrics.usageWarnRatio ? Style.error : Style.primary
            trackColor: Style.onSurface_12

            Rectangle {
                anchors.fill: parent
                radius: row.ringValue >= 0 ? width / 2 : Style.fullRadius(width, height)
                color: row.showAction ? Style.primaryContainer : row.ringValue >= 0 ? Style.withAlpha(Style.primary, Style.tonalTintAlpha) : "transparent"

                DSpinner {
                    anchors.centerIn: parent
                    visible: row.busy
                    size: FileBrowserMetrics.sidebarGlyphSize
                    color: Style.primary
                }

                FileIcon {
                    id: placeIcon

                    anchors.centerIn: parent
                    visible: !row.busy && !row.showAction
                    iconName: row.iconName
                    iconOverride: row.look?.icon ?? ""
                    glyph: row.glyph
                    preferGlyph: row.preferGlyph
                    filled: row.preferGlyph && row.selected
                    size: FileBrowserMetrics.sidebarGlyphSize
                    color: row.preferGlyph && row.ringValue < 0 ? row.contentColor : Style.primary
                    tint: row.look?.color || "transparent"
                }

                Loader {
                    anchors.right: placeIcon.right
                    anchors.bottom: placeIcon.bottom
                    visible: !row.busy && !row.showAction
                    active: (row.look?.emblem ?? "") !== ""
                    sourceComponent: Rectangle {
                        width: FileBrowserMetrics.emblemMinSize
                        height: width
                        radius: Style.fullRadius(width, height)
                        color: Style.surfaceContainerLowest

                        DSVGIcon {
                            anchors.centerIn: parent
                            source: Paths.resolveIconPath(row.look?.emblem ?? "")
                            size: parent.width - Style.spacingXS
                        }
                    }
                }

                DIcon {
                    anchors.centerIn: parent
                    visible: !row.busy && row.showAction
                    name: row.actionIcon
                    size: FileBrowserMetrics.sidebarGlyphSize
                    color: Style.onPrimaryContainer
                }

                DTooltipHost {
                    text: row.actionTooltip
                    target: actionArea
                    hoverArea: actionArea
                    enabled: actionArea.enabled
                }

                MouseArea {
                    id: actionArea

                    anchors.fill: parent
                    enabled: row.actionIcon !== "" && !row.busy && !row.iconOnly
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.actionTriggered()
                }
            }
        }

        ColumnLayout {
            id: labels

            visible: !row.iconOnly
            Layout.fillWidth: true
            spacing: Style.spacingXS

            RevealText {
                Layout.fillWidth: true
                text: row.label
                color: row.contentColor
                font.pixelSize: Style.fontSizeMedium
            }

            RevealText {
                Layout.fillWidth: true
                visible: row.subtitle !== ""
                text: row.subtitle
                color: row.selected || !row.enabled ? row.contentColor : Style.onSurfaceVariant
                font.pixelSize: Style.fontSizeSmall
            }
        }

        DIcon {
            visible: row.expandable && !row.iconOnly
            name: "expand_more"
            size: FileBrowserMetrics.sidebarGlyphSize
            color: row.contentColor
            rotation: row.expanded ? 180 : 0

            Behavior on rotation {
                enabled: FileBrowserMetrics.animationsEnabled
                DAnim {
                    duration: Style.expressiveDurations.expressiveDefaultSpatial
                    easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                }
            }
        }
    }
}

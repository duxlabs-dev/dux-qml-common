pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.DCommon.Common
import qs.DCommon.Widgets

GridLayout {
    id: root

    property string value: "integrated"
    // Apps that close a Hidden window another way say so here.
    property string hiddenDescription: I18n.tr("No title area, close with Esc", "window layout description")
    property color paneColor: Style.lightSurfaces ? "transparent" : Style.floatingWindowNestedSurface
    property color sidebarColor: paneColor
    // Share of the preview the sidebar takes, 0 for a window without one.
    property real previewSplit: SettingsMetrics.layoutPreviewSplit
    readonly property int focusIndex: Math.max(0, options.findIndex(option => option.value === value))
    readonly property var options: [
        {
            "value": "integrated",
            "label": I18n.tr("Integrated", "window layout: window buttons sit in the top row"),
            "description": I18n.tr("Buttons share the title row", "window layout description")
        },
        {
            "value": "handle",
            "label": I18n.tr("Handle", "window layout: a thin drag handle replaces the title row"),
            "description": I18n.tr("Thin drag handle, right-click for actions", "window layout description")
        },
        {
            "value": "hidden",
            "label": I18n.tr("Hidden", "window layout: no title area at all"),
            "description": root.hiddenDescription
        }
    ]

    signal chosen(string value)

    function choose(index) {
        const count = options.length;
        const target = (index + count) % count;
        chosen(options[target].value);
        tiles.itemAt(target)?.forceActiveFocus(Qt.TabFocusReason);
    }

    function chooseInRange(index) {
        if (index < 0 || index >= options.length)
            return false;
        choose(index);
        return true;
    }

    width: parent?.width ?? 0
    columns: Math.max(1, Math.min(options.length, Math.floor((width + columnSpacing) / (SettingsMetrics.layoutTileMinWidth + columnSpacing))))
    columnSpacing: Style.spacingS
    rowSpacing: Style.spacingS
    opacity: enabled ? 1 : SettingsMetrics.disabledOpacity
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true
    Accessible.role: Accessible.Grouping
    Accessible.name: I18n.tr("Layout", "noun, settings section title for arrangement options")

    Repeater {
        id: tiles

        model: root.options

        StyledButton {
            id: tile

            required property var modelData
            required property int index
            readonly property bool isActive: root.value === modelData.value

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            implicitWidth: SettingsMetrics.layoutTileMinWidth
            implicitHeight: tileContent.implicitHeight + Style.spacingS * 2
            radius: Style.cornerRadiusM
            color: SettingsMetrics.controlColor
            border.width: isActive ? Style.outlineWidthFocused : Style.layerOutlineWidth
            border.color: isActive ? Style.primary : Style.outlineMedium
            checkable: true
            checked: isActive
            // A radio group is one tab stop; arrows move the choice within it.
            focusPolicy: activeFocus || index === root.focusIndex ? Qt.StrongFocus : Qt.ClickFocus
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.label
            Accessible.description: modelData.description
            Keys.onLeftPressed: root.choose(index + (I18n.isRtl ? 1 : -1))
            Keys.onRightPressed: root.choose(index + (I18n.isRtl ? -1 : 1))
            Keys.onUpPressed: event => event.accepted = root.chooseInRange(index - root.columns)
            Keys.onDownPressed: event => event.accepted = root.chooseInRange(index + root.columns)
            onClicked: root.chosen(modelData.value)

            FocusRing {
                visible: tile.visualFocus
            }

            StateLayer {
                control: tile
                disabled: !tile.enabled
                stateColor: Style.primary
            }

            Column {
                id: tileContent

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Style.spacingS
                spacing: Style.spacingXS

                Rectangle {
                    id: mini

                    readonly property string layout: tile.modelData.value
                    readonly property real inset: Style.spacingXS
                    readonly property real headerBand: layout === "hidden" ? inset : inset * 2
                    readonly property real split: Math.round(width * root.previewSplit)
                    readonly property real seam: split > 0 ? split + inset / 2 : 0

                    width: parent.width
                    height: Math.round(width * SettingsMetrics.layoutPreviewRatio)
                    radius: Style.cornerRadiusS
                    color: Style.hostSurface
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: mini.seam
                        visible: mini.split > 0
                        color: root.sidebarColor
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: mini.width - mini.seam
                        color: root.paneColor
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: mini.inset
                        anchors.topMargin: mini.headerBand
                        width: mini.split - mini.inset
                        visible: mini.split > 0
                        radius: Style.cornerRadiusXS
                        color: SettingsMetrics.rowColor
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: mini.inset
                        anchors.topMargin: mini.headerBand
                        width: mini.width - mini.split - mini.inset * 2
                        radius: Style.cornerRadiusXS
                        color: SettingsMetrics.rowColor
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: mini.inset * 2
                        width: Style.spacingL
                        height: Style.spacingXS
                        radius: Style.fullRadius(width, height)
                        color: Style.primary
                        visible: mini.layout === "integrated"
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: (mini.headerBand - height) / 2
                        width: Math.round(mini.width * SettingsMetrics.layoutPreviewSplit)
                        height: Style.spacingXXS
                        radius: Style.fullRadius(width, height)
                        color: Style.surfaceVariantText
                        visible: mini.layout === "handle"
                    }
                }

                StyledText {
                    width: parent.width
                    topPadding: Style.spacingXS
                    text: tile.modelData.label
                    font.pixelSize: Style.fontSizeMedium
                    font.weight: Style.fontWeightMedium
                    color: tile.isActive ? Style.primary : Style.surfaceText
                    horizontalAlignment: Text.AlignLeft
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: tile.modelData.description
                    font.pixelSize: Style.fontSizeSmall
                    color: Style.surfaceVariantText
                    horizontalAlignment: Text.AlignLeft
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}

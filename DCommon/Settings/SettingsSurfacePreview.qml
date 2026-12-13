import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

// The surface roles nested as they are drawn, so a change to one reads against the others
Item {
    id: root

    // Tier names: host, card, chip, nested, tooltip
    property string highlightedTier: ""
    property bool interactive: false
    readonly property string hoveredTier: interactive && hover.hovered ? tierAt(hover.point.position) : ""

    signal tierClicked(string tier)

    function marked(tier) {
        return highlightedTier === tier || hoveredTier === tier;
    }

    function tierAt(position) {
        for (const item of [tooltipTier, nestedTier, chipTier, cardTier, host]) {
            if (item.contains(root.mapToItem(item, position)))
                return item.tier;
        }
        return "";
    }

    component TierRing: Rectangle {
        id: ring

        property bool shown: false
        property real baseRadius: 0

        anchors.fill: parent
        anchors.margins: -Style.focusRingOffset
        radius: ring.baseRadius + Style.focusRingOffset
        color: "transparent"
        border.width: Style.focusRingWidth
        border.color: Style.primary
        opacity: ring.shown ? 1 : 0
        visible: ring.opacity > 0

        Behavior on opacity {
            enabled: !Style.reduceMotion
            NumberAnimation {
                duration: Style.expressiveDurations.expressiveEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveEffects
            }
        }
    }

    component Layer: Rectangle {
        id: tierLayer

        property string tier: ""
        property bool marked: false
        property string label: ""
        default property alias content: body.data

        width: parent?.width ?? 0
        height: body.y + body.height + Style.spacingM

        StyledText {
            id: caption
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: Style.spacingM
            text: tierLayer.label
            font.pixelSize: Style.fontSizeSmall
            font.weight: Style.fontWeightMedium
            color: Style.surfaceText
        }

        Column {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: caption.bottom
            anchors.leftMargin: Style.spacingM
            anchors.rightMargin: Style.spacingM
            anchors.topMargin: Style.spacingS
        }

        TierRing {
            shown: tierLayer.marked
            baseRadius: tierLayer.radius
        }
    }

    width: parent?.width ?? 0
    height: host.height

    HoverHandler {
        id: hover
        enabled: root.interactive
        cursorShape: root.hoveredTier !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
        enabled: root.interactive
        onTapped: eventPoint => {
            const tier = root.tierAt(eventPoint.position);
            if (tier !== "")
                root.tierClicked(tier);
        }
    }

    Layer {
        id: host
        tier: "host"
        marked: root.marked(tier)
        label: I18n.tr("Host", "surface role")
        color: Style.hostSurface
        radius: Style.cornerRadiusL
        border.width: Style.layerOutlineWidth
        border.color: Style.withAlpha(Style.outline, Style.layerOutlineOpacity)

        Layer {
            id: cardTier
            tier: "card"
            marked: root.marked(tier)
            label: I18n.tr("Cards", "surface role")
            color: Style.cardSurface
            radius: Style.cornerRadiusM
            border.width: Style.layerOutlineWidth
            border.color: Style.outlineMedium

            Layer {
                id: chipTier
                tier: "chip"
                marked: root.marked(tier)
                label: I18n.tr("Chip", "surface role")
                color: Style.chipSurface
                radius: Style.cornerRadiusS

                Column {
                    width: parent.width
                    spacing: Style.spacingS

                    Rectangle {
                        id: nestedTier

                        readonly property string tier: "nested"

                        width: parent.width
                        height: nestedLabel.height + Style.spacingM * 2
                        color: Style.chipSurfaceNested
                        radius: Style.cornerRadiusXS

                        StyledText {
                            id: nestedLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Nested chip", "surface role")
                            font.pixelSize: Style.fontSizeSmall
                            font.weight: Style.fontWeightMedium
                            color: Style.surfaceText
                        }

                        TierRing {
                            shown: root.marked(nestedTier.tier)
                            baseRadius: nestedTier.radius
                        }
                    }

                    Rectangle {
                        id: tooltipTier

                        readonly property string tier: "tooltip"

                        anchors.horizontalCenter: parent.horizontalCenter
                        width: tooltipLabel.implicitWidth + Style.spacingM * 2
                        height: tooltipLabel.implicitHeight + Style.spacingS * 2
                        color: Style.tooltipSurface
                        radius: Style.cornerRadiusXS

                        StyledText {
                            id: tooltipLabel
                            anchors.centerIn: parent
                            text: I18n.tr("Tooltip", "surface role")
                            font.pixelSize: Style.fontSizeSmall
                            color: Style.tooltipText
                        }

                        TierRing {
                            shown: root.marked(tooltipTier.tier)
                            baseRadius: tooltipTier.radius
                        }
                    }
                }
            }
        }
    }
}

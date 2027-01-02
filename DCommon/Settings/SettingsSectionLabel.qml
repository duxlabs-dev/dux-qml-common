import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

Item {
    id: root

    property string text: ""
    property string description: ""
    property alias actions: actionsRow.data
    property bool collapsible: false
    property bool expanded: true
    property real topGap: SettingsMetrics.sectionLabelTopGap
    property real bottomGap: SettingsMetrics.sectionLabelBottomGap
    property bool pointerFocused: false

    activeFocusOnTab: collapsible && enabled
    onActiveFocusChanged: {
        if (!activeFocus)
            pointerFocused = false;
    }
    Accessible.role: collapsible ? Accessible.Button : Accessible.StaticText
    Accessible.name: text
    Accessible.description: description
    Accessible.onPressAction: {
        if (collapsible && enabled)
            toggleRequested();
    }

    Keys.onPressed: event => {
        if (!collapsible || !enabled)
            return;
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Return:
        case Qt.Key_Enter:
            toggleRequested();
            event.accepted = true;
            break;
        }
    }

    FocusRing {
        id: labelRing
        anchors.fill: headerHit
        radius: headerHit.radius + Style.focusRingOffset
        visible: root.activeFocus && !root.pointerFocused && root.collapsible
    }

    signal toggleRequested

    width: parent?.width ?? 0
    readonly property real descriptionTop: text === "" ? 0 : label.implicitHeight + Style.spacingXS
    readonly property real textHeight: description !== "" ? descriptionTop + descriptionText.height : label.implicitHeight
    readonly property real headerHeight: {
        if (text === "" && description === "")
            return 0;
        return Math.max(textHeight, collapsible ? caret.height : 0, description !== "" ? actionsRow.height : 0);
    }
    readonly property real textTop: topGap + (headerHeight - textHeight) / 2

    height: topGap + headerHeight + bottomGap

    StyledText {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: Style.spacingS
        anchors.right: actionsRow.left
        anchors.rightMargin: Style.spacingS
        y: root.textTop
        visible: root.text !== ""
        text: root.text
        font.pixelSize: Style.fontSizeMedium
        font.weight: Style.fontWeightMedium
        color: Style.primary
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignLeft
    }

    StyledText {
        id: descriptionText
        anchors.left: parent.left
        anchors.right: actionsRow.left
        anchors.leftMargin: Style.spacingS
        anchors.rightMargin: actionsRow.width > 0 ? Style.spacingS : 0
        y: root.textTop + root.descriptionTop
        visible: root.description !== ""
        text: root.description
        font.pixelSize: Style.fontSizeSmall
        color: Style.onSurfaceVariant
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignLeft
    }

    Row {
        id: actionsRow
        anchors.right: root.collapsible ? caret.left : parent.right
        anchors.rightMargin: Style.spacingS
        y: root.topGap + (root.headerHeight - height) / 2
        spacing: Style.spacingXS
    }

    DIcon {
        id: caret
        anchors.right: parent.right
        anchors.rightMargin: Style.spacingS
        y: root.topGap + (root.headerHeight - height) / 2
        name: "expand_more"
        size: Style.iconSize
        color: Style.surfaceVariantText
        visible: root.collapsible
        rotation: root.expanded ? 180 : 0

        Behavior on rotation {
            NumberAnimation {
                duration: Style.expressiveDurations.expressiveDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
            }
        }
    }

    Rectangle {
        id: headerHit
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: root.topGap - Style.spacingXS
        anchors.bottomMargin: root.bottomGap - Style.spacingXS
        radius: Style.cornerRadiusS
        color: "transparent"
        visible: root.collapsible
        z: -1

        StateLayer {
            stateColor: Style.primary
            cornerRadius: parent.radius
            focused: labelRing.visible
            onClicked: {
                root.pointerFocused = true;
                root.forceActiveFocus(Qt.MouseFocusReason);
                root.toggleRequested();
            }
        }
    }
}

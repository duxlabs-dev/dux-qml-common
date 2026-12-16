import QtQuick
import qs.DCommon.Common

Item {
    id: root

    required property var controls
    property string title: ""
    property real titleFontSize: Style.fontSizeLarge
    property int titleWeight: Style.fontWeightMedium
    property int titleAlignment: Text.AlignHCenter
    property bool wrapTitle: false
    property real horizontalPadding: -1
    property real verticalPadding: Style.windowChromeInset
    property real bottomPadding: Style.windowChromeInset
    property bool showDivider: false // !TODO: plugin compat, the header no longer draws a divider
    property string subtitle: ""
    property string iconName: "" // !TODO: plugin compat, the header no longer draws an icon
    property bool closeEnabled: true
    property bool closeVisible: true
    property string closeTooltipText: ""
    // Only the button cluster, for a row the app shares with it; the caller gives the height and owns dragging.
    property bool buttonsOnly: false
    property bool buttonsDivider: false
    default property alias actions: extraActions.data

    readonly property bool compositorDecorated: controls !== null && !Host.ownWindowDecorations
    readonly property bool hasActions: extraActions.implicitWidth > 0
    readonly property bool collapsed: compositorDecorated && !hasActions
    readonly property bool centered: titleAlignment === Text.AlignHCenter
    readonly property real edgeInset: horizontalPadding >= 0 ? horizontalPadding : Style.windowChromeInset
    readonly property real titleGap: horizontalPadding >= 0 ? horizontalPadding : Style.spacingM
    readonly property real buttonsReserve: collapsed ? 0 : buttons.width + edgeInset + titleGap
    readonly property real rowReserve: collapsed ? 0 : buttons.width + edgeInset + buttons.spacing

    signal closeRequested

    implicitWidth: buttonsOnly ? buttonsReserve : 0
    implicitHeight: {
        if (collapsed)
            return buttonsOnly ? 0 : Math.min(verticalPadding, Style.windowInset);
        return verticalPadding + Math.max(Style.windowButtonSize, buttonsOnly ? 0 : titleColumn.implicitHeight) + bottomPadding;
    }
    height: implicitHeight
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    component WindowButton: DActionButton {
        buttonSize: Style.windowButtonSize
        iconSize: Style.iconSizeSmall
        iconColor: Style.onSurfaceVariant
    }

    MouseArea {
        anchors.left: parent.left
        anchors.right: buttons.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.rightMargin: Style.spacingM
        enabled: root.controls !== null && !root.compositorDecorated && !root.buttonsOnly
        onPressed: root.controls.tryStartMove()
        onDoubleClicked: root.controls.tryToggleMaximize()
    }

    Column {
        id: titleColumn
        width: root.centered ? Math.max(0, root.width - 2 * Math.max(root.edgeInset, root.buttonsReserve)) : Math.max(0, root.width - root.edgeInset - root.buttonsReserve)
        x: root.centered ? (root.width - width) / 2 : (LayoutMirroring.enabled ? root.buttonsReserve : root.edgeInset)
        y: root.verticalPadding + Math.max(0, (Style.windowButtonSize - implicitHeight) / 2)
        spacing: Style.spacingXS
        visible: !root.compositorDecorated && !root.buttonsOnly

        StyledText {
            width: parent.width
            text: root.title
            font.pixelSize: root.titleFontSize
            font.weight: root.titleWeight
            color: Style.surfaceText
            horizontalAlignment: root.titleAlignment
            elide: root.wrapTitle ? Text.ElideNone : Text.ElideRight
            wrapMode: root.wrapTitle ? Text.Wrap : Text.NoWrap
        }

        StyledText {
            width: parent.width
            text: root.subtitle
            font.pixelSize: Style.fontSizeSmall
            color: Style.surfaceTextMedium
            horizontalAlignment: root.titleAlignment
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            visible: text !== ""
        }
    }

    Row {
        id: buttons
        anchors.right: parent.right
        anchors.rightMargin: root.edgeInset
        y: root.buttonsOnly ? (root.height - height) / 2 : root.verticalPadding
        height: Style.windowButtonSize
        spacing: Style.windowChromeGap - (Style.windowButtonSize - Style.iconSizeSmall)

        Item {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.buttonsDivider && !root.compositorDecorated
            width: Style.iconSizeSmall
            height: Style.iconSizeSmall

            Rectangle {
                anchors.centerIn: parent
                width: Style.outlineWidth
                height: parent.height
                color: Style.outlineVariant
            }
        }

        Row {
            id: extraActions
            anchors.verticalCenter: parent.verticalCenter
            spacing: buttons.spacing
        }

        WindowButton {
            objectName: "minimizeWindow"
            visible: !root.compositorDecorated && (root.controls?.canMinimize ?? false)
            iconName: "minimize"
            Accessible.name: I18n.tr("Minimize")
            onClicked: root.controls.tryMinimize()
        }

        WindowButton {
            objectName: "maximizeWindow"
            visible: !root.compositorDecorated && (root.controls?.canMaximize ?? false)
            iconName: root.controls?.targetWindow?.maximized ? "fullscreen_exit" : "fullscreen"
            Accessible.name: root.controls?.targetWindow?.maximized ? I18n.tr("Restore") : I18n.tr("Maximize")
            onClicked: root.controls.tryToggleMaximize()
        }

        WindowButton {
            objectName: "closeWindow"
            visible: root.closeVisible && !root.compositorDecorated
            enabled: root.closeEnabled
            iconName: "close"
            tooltipText: root.closeTooltipText || null
            Accessible.name: root.closeTooltipText || I18n.tr("Close")
            onClicked: root.closeRequested()
        }
    }
}

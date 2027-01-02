import QtQuick
import QtQuick.Window
import qs.DCommon.Common
import "../Common/FocusNavigation.js" as FocusNavigation

FocusScope {
    id: root

    property string title: ""
    property string iconName: "" // !TODO: plugin compat, the window header no longer draws an icon
    property string supportingText: ""
    property var windowControls: null
    property bool closeEnabled: true
    property bool acceptEnabled: true
    property bool embedded: true
    property bool popout: false
    property bool opened: true
    readonly property bool nativeWindow: windowControls !== null
    property real contentSpacing: Style.spacingM
    property real actionSpacing: contentSpacing
    property real padding: Style.spacingL
    property real maximumWidth: Style.dialogMaxWidth
    property real maximumHeight: Infinity
    property color surfaceColor: nativeWindow ? Style.cardSurface : Style.hostSurface
    property real surfaceRadius: nativeWindow ? Style.windowRadius : Style.cornerRadiusXL
    default property alias content: body.data
    property alias actions: actionFlow.data
    property alias headerActions: header.actions
    readonly property alias contentItem: body
    readonly property real actionWidth: surface.width - padding * 2
    readonly property real contentHeight: scrollBody.implicitHeight
    readonly property real focusPadding: Style.focusRingOffset + Style.focusRingWidth
    readonly property real availableContentHeight: Math.max(0, scroll.height - focusPadding * 2)
    readonly property real bodyTop: {
        if (popout || header.collapsed)
            return padding;
        return nativeWindow ? header.height : header.y + header.height + contentSpacing;
    }
    readonly property bool active: embedded || opened || surface.opacity > 0

    signal accepted
    signal rejected

    implicitWidth: maximumWidth
    implicitHeight: bodyTop + scrollBody.implicitHeight + actionFlow.implicitHeight + padding + (actionFlow.implicitHeight > 0 ? actionSpacing : 0)
    focus: embedded || opened
    Accessible.role: Accessible.Dialog
    Accessible.name: title
    Accessible.description: supportingText
    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_Right:
            // auto-repeat walks the action row, so these bypass the repeat guard below
            if (!root.embedded && !root.opened)
                return;
            // focused content keeps horizontal keys (text inputs ignore them at their edges
            // and the event bubbles here); only the scope and the action row navigate buttons
            if (windowActiveFocusItem && windowActiveFocusItem !== root && !FocusNavigation.containsFocus(actionFlow))
                return;
            event.accepted = FocusNavigation.handleHorizontalKey(event, actionFlow.data, I18n.isRtl);
            return;
        }
        if (event.isAutoRepeat || (!root.embedded && !root.opened))
            return;
        switch (event.key) {
        case Qt.Key_Escape:
            if (!root.closeEnabled)
                return;
            root.rejected();
            event.accepted = true;
            return;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (!root.acceptEnabled)
                return;
            root.accepted();
            event.accepted = true;
            return;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            // only stops handle Tab themselves; from anywhere else it could start behind the dialog
            if (!root.overlayOpen || event.modifiers & (Qt.ControlModifier | Qt.AltModifier))
                return;
            root.focusEnd(event.key === Qt.Key_Backtab);
            event.accepted = true;
            return;
        }
    }

    function revealFocus() {
        const item = root.Window.window?.activeFocusItem;
        if (!item || !root.visible)
            return;
        let target = item;
        let ancestor = item;
        while (ancestor && ancestor !== body) {
            if (typeof ancestor.getActiveFocus === "function")
                target = ancestor;
            ancestor = ancestor.parent;
        }
        if (!ancestor)
            return;
        const point = target.mapToItem(scroll.contentItem, 0, 0);
        scroll.revealRange(point.y - root.focusPadding, point.y + target.height + root.focusPadding);
    }

    readonly property Item windowActiveFocusItem: root.Window.window?.activeFocusItem ?? null
    // A window that loses and regains the focus hands it back to the same item, which is no reason to scroll.
    property Item revealedItem: null
    readonly property bool presented: active && visible && (root.Window.window?.visible ?? false)
    onPresentedChanged: {
        if (!presented)
            revealedItem = null;
    }
    onWindowActiveFocusItemChanged: {
        if (windowActiveFocusItem && windowActiveFocusItem !== revealedItem) {
            revealedItem = windowActiveFocusItem;
            revealFocus();
        }
        if (overlayOpen && !FocusNavigation.keepsFocus(root, windowActiveFocusItem))
            Qt.callLater(reclaimFocus);
    }

    // An overlay shares its window with the app and a FocusScope doesn't fence Tab, so focus would walk out behind
    // the scrim, where Escape no longer reaches the dialog. The empty items around surface catch Tab at either end
    // and wrap it, so focus that still gets out was taken by something else and goes back to where it was.
    readonly property bool overlayOpen: !embedded && opened && visible
    property real overlayOpenedAt: 0
    onOverlayOpenChanged: overlayOpenedAt = overlayOpen ? Date.now() : 0

    function focusEnd(last) {
        const stops = FocusNavigation.tabStops(surface);
        (stops[last ? stops.length - 1 : 0] ?? root).forceActiveFocus(Qt.TabFocusReason);
    }

    function reclaimFocus() {
        const item = windowActiveFocusItem;
        if (!overlayOpen || !item || FocusNavigation.keepsFocus(root, item))
            return;
        root.forceActiveFocus(Qt.TabFocusReason);
        // the scope skips a disabled item by itself, but not a hidden one
        if (!windowActiveFocusItem.visible) {
            surface.forceActiveFocus();
            surface.focus = false;
        }
    }

    data: [
        Rectangle {
            anchors.fill: parent
            visible: !root.embedded && (root.opened || opacity > 0)
            color: Style.backdropColor
            opacity: root.opened ? Style.scrimAlpha : 0

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    if (root.closeEnabled)
                        root.rejected();
                }
            }

            Behavior on opacity {
                enabled: !Style.reduceMotion
                DAnim {
                    duration: Style.expressiveDurations.expressiveEffects
                    easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                }
            }
        },
        Item {
            activeFocusOnTab: root.overlayOpen
            onActiveFocusChanged: {
                if (activeFocus)
                    root.focusEnd(true);
            }
        },
        Item {
            id: surface

            anchors.centerIn: parent
            width: root.embedded ? parent.width : Math.max(0, Math.min(root.maximumWidth, parent.width - root.padding * 2))
            height: root.embedded ? parent.height : Math.max(0, Math.min(root.implicitHeight, root.maximumHeight, parent.height - root.padding * 2))
            visible: root.embedded || root.opened || opacity > 0
            enabled: root.embedded || root.opened
            property real entryScale: root.embedded || root.opened ? 1 : Style.popupEnterScale
            scale: Math.min(1, entryScale)
            opacity: root.embedded || root.opened ? 1 : 0

            Behavior on entryScale {
                enabled: !root.embedded && !Style.reduceMotion
                DAnim {
                    duration: Style.expressiveDurations.expressiveDefaultSpatial
                    easing.bezierCurve: Style.expressiveCurves.expressiveDefaultSpatial
                }
            }
            Behavior on opacity {
                enabled: !root.embedded && !Style.reduceMotion
                DAnim {
                    duration: Style.expressiveDurations.expressiveEffects
                    easing.bezierCurve: Style.expressiveCurves.expressiveEffects
                }
            }

            ElevationShadow {
                anchors.fill: parent
                visible: !root.embedded
                level: Style.elevationLevel3
                targetRadius: root.surfaceRadius
                targetColor: root.surfaceColor
                borderWidth: Style.layerOutlineWidth
                borderColor: Style.outlineMedium
                shadowEnabled: Style.elevationEnabled
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.embedded
                hoverEnabled: true
            }

            DWindowHeader {
                id: header

                x: root.nativeWindow ? 0 : root.padding
                y: root.nativeWindow ? 0 : root.padding
                width: parent.width - (root.nativeWindow ? 0 : root.padding * 2)
                visible: !root.popout
                controls: root.windowControls
                title: root.title
                titleAlignment: root.nativeWindow ? Text.AlignHCenter : Text.AlignLeft
                titleFontSize: root.nativeWindow ? Style.fontSizeMedium : Style.fontSizeXLarge
                titleWeight: root.nativeWindow ? Style.fontWeightMedium : Style.fontWeight
                wrapTitle: !root.nativeWindow
                horizontalPadding: root.nativeWindow ? -1 : 0
                verticalPadding: root.nativeWindow ? Style.windowChromeInset : 0
                closeEnabled: root.closeEnabled
                closeVisible: root.nativeWindow
                onCloseRequested: root.rejected()
            }

            DFlickable {
                id: scroll

                x: root.padding - root.focusPadding
                y: root.bodyTop - root.focusPadding
                width: parent.width - root.padding * 2 + root.focusPadding * 2
                height: Math.max(0, actionFlow.y - y - (actionFlow.height > 0 ? root.actionSpacing : 0) + root.focusPadding)
                contentWidth: width
                contentHeight: scrollBody.implicitHeight + root.focusPadding * 2
                clip: true

                Column {
                    id: scrollBody
                    x: root.focusPadding
                    y: root.focusPadding
                    width: scroll.width - root.focusPadding * 2
                    spacing: root.contentSpacing

                    StyledText {
                        width: parent.width
                        text: root.supportingText
                        color: Style.onSurfaceVariant
                        font.pixelSize: Style.fontSizeMedium
                        wrapMode: Text.Wrap
                        visible: text.length > 0
                    }

                    Column {
                        id: body
                        width: parent.width
                        spacing: root.contentSpacing
                    }
                }
            }

            Flow {
                id: actionFlow

                readonly property real naturalWidth: children.reduce((total, item) => total + (item.visible ? item.width + spacing : 0), -spacing)
                width: Math.min(Math.max(0, naturalWidth), parent.width - root.padding * 2)
                anchors.right: parent.right
                anchors.rightMargin: root.padding
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.padding
                spacing: Style.spacingS
            }
        },
        Item {
            activeFocusOnTab: root.overlayOpen
            onActiveFocusChanged: {
                if (activeFocus)
                    root.focusEnd(false);
            }
        }
    ]
}

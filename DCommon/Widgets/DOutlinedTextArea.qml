pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// A multi-line outlined field. Looks like an outlined DTextField with the label always floated;
// the text wraps anywhere and scrolls with the cursor. Enter emits accepted(), Shift+Enter inserts a line break.
// `readOnly` keeps the focus where a disabled field would drop it.
Item {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property alias text: edit.text
    property alias cursorPosition: edit.cursorPosition
    property alias readOnly: edit.readOnly
    property alias inputMethodHints: edit.inputMethodHints
    property string label: ""
    property string supportingText: ""
    property bool error: false
    property real cornerRadius: Style.cornerRadiusL
    // Shows a button at the top end that emits pasteClicked(). The caller supplies its icon and name.
    property bool showPasteButton: false
    property string pasteIconName: "content_paste"
    property string pasteAccessibleName: ""

    signal accepted
    signal pasteClicked

    // The input takes the focus, not the item around it.
    function focusInput() {
        edit.forceActiveFocus();
    }

    function shake() {
        shaker.shake();
    }

    function submit(event) {
        if (event.modifiers & Qt.ShiftModifier) {
            event.accepted = false;
            return;
        }
        accepted();
    }

    readonly property real labelLineHeight: Math.max(Style.outlinedFieldLabelLineHeight, Math.ceil(Style.fontSizeSmall * 4 / 3))
    readonly property color supportColor: {
        if (!enabled)
            return Style.onSurface_38;
        return error ? Style.error : Style.onSurfaceVariant;
    }

    implicitHeight: box.height + (support.visible ? Style.spacingXXS + support.height : 0)
    transform: DShake {
        id: shaker
    }

    StyledRect {
        id: box
        width: parent.width
        height: Style.textEditHeight + (labelText.visible ? root.labelLineHeight : 0)
        radius: root.cornerRadius
        color: hover.hovered ? Style.surfaceHover : Style.withAlpha(Style.surfaceText, 0)
        border.width: Style.outlineWidth
        border.color: {
            if (!root.enabled)
                return Style.onSurface_10;
            return root.error ? Style.error : Style.outlineVariant;
        }

        Behavior on color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }

        Behavior on border.color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }

        HoverHandler {
            id: hover
            enabled: root.enabled
            cursorShape: Qt.IBeamCursor
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.enabled
            onPressed: edit.forceActiveFocus()
        }

        DFlickable {
            id: scroll
            anchors.left: parent.left
            anchors.right: pasteButton.visible ? pasteButton.left : parent.right
            anchors.top: labelText.visible ? labelText.bottom : parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: Style.spacingL
            anchors.rightMargin: pasteButton.visible ? 0 : Style.spacingL
            anchors.topMargin: labelText.visible ? 0 : Style.spacingS
            anchors.bottomMargin: Style.spacingS
            clip: true
            contentWidth: width
            contentHeight: edit.height
            fadeEdges: false

            TextEdit {
                id: edit
                width: scroll.width
                height: Math.max(contentHeight, scroll.height)
                wrapMode: TextEdit.WrapAnywhere
                enabled: root.enabled
                color: root.enabled ? Style.surfaceText : Style.onSurface_38
                selectionColor: Style.primary
                selectedTextColor: Style.onPrimary
                font.pixelSize: Style.fontSizeMedium
                font.family: Style.fontFamily
                font.weight: Style.fontWeight
                selectByMouse: true
                activeFocusOnTab: true
                Accessible.role: Accessible.EditableText
                Accessible.name: root.label
                Accessible.description: root.supportingText
                Keys.onReturnPressed: event => root.submit(event)
                Keys.onEnterPressed: event => root.submit(event)
                cursorDelegate: DTextCursor {
                    color: root.error ? Style.error : Style.primary
                    x: edit.cursorRectangle.x
                    y: edit.cursorRectangle.y
                    height: edit.cursorRectangle.height
                    shown: edit.cursorVisible

                    readonly property int editCursorPosition: edit.cursorPosition
                    readonly property string editText: edit.text

                    onEditCursorPositionChanged: resetBlink()
                    onEditTextChanged: resetBlink()
                }
                onCursorRectangleChanged: {
                    if (scroll.height <= 0)
                        return;
                    const top = cursorRectangle.y;
                    const bottom = top + cursorRectangle.height;
                    if (top < scroll.contentY)
                        scroll.contentY = top;
                    else if (bottom > scroll.contentY + scroll.height)
                        scroll.contentY = bottom - scroll.height;
                }
            }
        }

        StyledText {
            id: labelText
            anchors.left: scroll.left
            anchors.right: scroll.right
            anchors.top: parent.top
            anchors.topMargin: Style.spacingS
            height: root.labelLineHeight
            visible: text !== ""
            text: root.label
            horizontalAlignment: Text.AlignLeft
            font.pixelSize: Style.fontSizeSmall
            color: root.supportColor
        }

        DIconButton {
            id: pasteButton
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.spacingXS
            visible: root.showPasteButton
            iconName: root.pasteIconName
            Accessible.name: root.pasteAccessibleName
            enabled: root.enabled && !root.readOnly
            onClicked: root.pasteClicked()
        }
    }

    StyledText {
        id: support
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.spacingL
        anchors.rightMargin: Style.spacingL
        y: box.height + Style.spacingXXS
        visible: root.supportingText !== ""
        text: root.supportingText
        horizontalAlignment: Text.AlignLeft
        font.pixelSize: Style.fontSizeSmall
        lineHeightMode: Text.FixedHeight
        lineHeight: root.labelLineHeight
        color: root.supportColor
        wrapMode: Text.WordWrap
    }
}

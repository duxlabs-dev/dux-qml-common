pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// A multi-line outlined field. Looks like an outlined DTextField with the label always in the outline's notch;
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
    property real cornerRadius: Style.cornerRadiusXS
    // Shows a button at the top end that emits pasteClicked(). The caller supplies its icon and tooltip.
    property bool showPasteButton: false
    property string pasteIconName: "content_paste"
    property string pasteTooltip: ""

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

    readonly property real lineWidth: edit.activeFocus ? Style.outlineWidthFocused : Style.outlineWidth
    readonly property bool hotHover: hover.hovered && !edit.activeFocus
    readonly property color lineColor: !enabled ? Style.onSurface_12 : error ? (hotHover ? Style.onErrorContainer : Style.error) : edit.activeFocus ? Style.primary : hotHover ? Style.onSurface : Style.outline
    readonly property color labelColor: !enabled ? Style.onSurface_38 : error ? (hotHover ? Style.onErrorContainer : Style.error) : edit.activeFocus ? Style.primary : hotHover ? Style.onSurface : Style.onSurfaceVariant
    // the outline leaves a gap behind the label
    readonly property real gapStart: labelText.x - Style.spacingXS
    readonly property real gapEnd: label !== "" ? labelText.x + labelText.width + Style.spacingXS : gapStart

    implicitHeight: box.y + box.height + (support.visible ? Style.spacingXS + support.height : 0)
    transform: DShake {
        id: shaker
    }

    Item {
        id: box
        y: root.label !== "" ? Style.outlinedFieldLabelLineHeight / 2 : 0
        width: parent.width
        height: Style.textEditHeight

        HoverHandler {
            id: hover
            enabled: root.enabled
            cursorShape: Qt.IBeamCursor
        }

        // the outline in three clipped pieces so the label's notch stays open
        Repeater {
            model: 3

            Item {
                id: piece
                required property int index

                x: index === 0 ? 0 : index === 1 ? root.gapStart : root.gapEnd
                y: index === 1 ? box.height / 2 : 0
                width: Math.max(0, index === 0 ? root.gapStart : index === 1 ? root.gapEnd - root.gapStart : box.width - root.gapEnd)
                height: box.height - y
                clip: true
                visible: index !== 1 || root.label !== ""

                Rectangle {
                    x: -piece.x
                    y: -piece.y
                    width: box.width
                    height: box.height
                    radius: root.cornerRadius
                    color: "transparent"
                    border.width: root.lineWidth
                    border.color: root.lineColor
                    antialiasing: true

                    Behavior on border.color {
                        enabled: !Style.reduceMotion
                        DColorAnim {
                            duration: Style.expressiveDurations.expressiveFastEffects
                            easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
                        }
                    }
                }
            }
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
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: Style.spacingL
            anchors.rightMargin: pasteButton.visible ? 0 : Style.spacingL
            anchors.topMargin: Style.spacingM
            anchors.bottomMargin: Style.spacingM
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
                    color: edit.color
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

        DIconButton {
            id: pasteButton
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.spacingXS
            visible: root.showPasteButton
            iconName: root.pasteIconName
            tooltipText: root.pasteTooltip
            Accessible.name: tooltipText
            enabled: root.enabled && !root.readOnly
            onClicked: root.pasteClicked()
        }
    }

    StyledText {
        id: labelText
        anchors.left: parent.left
        anchors.leftMargin: Style.spacingL
        height: Style.outlinedFieldLabelLineHeight
        verticalAlignment: Text.AlignVCenter
        text: root.label
        font.pixelSize: Style.fontSizeSmall
        color: root.labelColor
    }

    StyledText {
        id: support
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Style.spacingL
        anchors.rightMargin: Style.spacingL
        y: box.y + box.height + Style.spacingXS
        visible: root.supportingText !== ""
        text: root.supportingText
        font.pixelSize: Style.fontSizeSmall
        lineHeightMode: Text.FixedHeight
        lineHeight: Style.outlinedFieldLabelLineHeight
        color: !root.enabled ? Style.onSurface_38 : root.error ? Style.error : Style.onSurfaceVariant
        wrapMode: Text.WordWrap
    }
}

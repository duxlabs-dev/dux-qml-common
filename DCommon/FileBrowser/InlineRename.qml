pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

FocusScope {
    id: field

    required property string name
    property bool isDir: false
    property bool multiline: false
    property real maxHeight: 0

    readonly property string currentText: editorLoader.item?.text ?? ""
    readonly property string trimmed: currentText.trim()
    readonly property bool valid: FileFormat.validName(currentText)
    property bool _done: false

    signal committed(string name)
    signal cancelled

    function cancel() {
        if (_done)
            return;
        _done = true;
        field.cancelled();
    }

    function begin() {
        _done = false;
        editorLoader.item?.begin();
    }

    function commit() {
        if (_done)
            return;
        if (!valid) {
            invalidHint.showNow();
            return;
        }
        if (trimmed === name) {
            cancel();
            return;
        }
        _done = true;
        field.committed(trimmed);
    }

    implicitWidth: editorLoader.implicitWidth
    implicitHeight: editorLoader.implicitHeight
    onActiveFocusChanged: {
        if (!activeFocus)
            cancel();
    }

    Loader {
        id: editorLoader

        anchors.fill: parent
        sourceComponent: field.multiline ? multiEditor : singleEditor
    }

    Component {
        id: singleEditor

        DTextField {
            id: singleField

            function begin() {
                text = field.name;
                forceActiveFocus();
                select(0, FileFormat.stemLength(field.name, field.isDir));
            }

            height: Style.buttonHeightXXS
            topPadding: 0
            bottomPadding: 0
            outlined: true
            isError: text !== "" && !field.valid
            onAccepted: field.commit()
            Keys.onEscapePressed: event => {
                event.accepted = true;
                field.cancel();
            }
            Keys.onReturnPressed: event => event.accepted = true
            Keys.onEnterPressed: event => event.accepted = true
            // Keys the field leaves unhandled, like an arrow at the end of the text, must not reach the file view
            Keys.onPressed: event => event.accepted = true

            Rectangle {
                anchors.fill: parent
                z: -1
                radius: singleField.cornerRadius
                color: Style.chipSurface
            }
        }
    }

    Component {
        id: multiEditor

        StyledRect {
            id: box

            property alias text: multiEdit.text

            function begin() {
                multiEdit.text = field.name;
                multiEdit.forceActiveFocus();
                multiEdit.select(0, FileFormat.stemLength(field.name, field.isDir));
            }

            readonly property real padV: Style.spacingXS
            readonly property real padH: Style.spacingS
            readonly property real desiredHeight: Math.max(Style.buttonHeightXXS, multiEdit.contentHeight + padV * 2)

            implicitHeight: field.maxHeight > 0 ? Math.min(field.maxHeight, desiredHeight) : desiredHeight
            radius: Style.cornerRadiusS
            color: Style.chipSurface
            border.color: (multiEdit.text !== "" && !field.valid) ? Style.error : (multiEdit.activeFocus ? Style.primary : Style.outlineVariant)
            border.width: multiEdit.activeFocus || (multiEdit.text !== "" && !field.valid) ? Style.outlineWidthFocused : Style.outlineWidth
            // Keys the field leaves unhandled must not reach the file view
            Keys.onPressed: event => event.accepted = true

            Flickable {
                id: scroll

                function ensureCursorVisible() {
                    if (height <= 0)
                        return;
                    const r = multiEdit.cursorRectangle;
                    if (r.y < contentY) {
                        contentY = r.y;
                        return;
                    }
                    if (r.y + r.height > contentY + height)
                        contentY = r.y + r.height - height;
                }

                anchors.fill: parent
                anchors.leftMargin: box.padH
                anchors.rightMargin: box.padH
                anchors.topMargin: box.padV
                anchors.bottomMargin: box.padV
                clip: true
                contentWidth: width
                contentHeight: multiEdit.contentHeight
                interactive: contentHeight > height

                TextEdit {
                    id: multiEdit

                    width: scroll.width
                    height: Math.max(scroll.height, contentHeight)
                    color: Style.surfaceText
                    selectionColor: Style.primary
                    selectedTextColor: Style.onPrimary
                    font.family: Style.fontFamily
                    font.weight: Style.fontWeight
                    font.pixelSize: FileBrowserSettings.fileNamePixelSize
                    wrapMode: TextEdit.WrapAtWordBoundaryOrAnywhere
                    horizontalAlignment: TextEdit.AlignHCenter
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    onCursorRectangleChanged: scroll.ensureCursorVisible()
                    onTextChanged: {
                        if (text.indexOf("\n") !== -1 || text.indexOf("\r") !== -1) {
                            const pos = cursorPosition;
                            text = text.replace(/\r?\n/g, " ");
                            cursorPosition = Math.min(pos, text.length);
                        }
                    }
                    Keys.onEscapePressed: event => {
                        event.accepted = true;
                        field.cancel();
                    }
                    Keys.onReturnPressed: event => {
                        event.accepted = true;
                        field.commit();
                    }
                    Keys.onEnterPressed: event => {
                        event.accepted = true;
                        field.commit();
                    }
                }
            }
        }
    }

    DTooltipHost {
        id: invalidHint

        target: field
        side: "bottom"
        text: I18n.tr("A name cannot be empty or contain a slash", "inline rename validation message")
    }
}

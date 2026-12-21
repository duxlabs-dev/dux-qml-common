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

    readonly property string currentText: editorLoader.item?.displayText ?? editorLoader.item?.text ?? ""
    readonly property string trimmed: currentText.trim()
    readonly property bool valid: FileFormat.validName(currentText)
    property bool _done: false

    signal committed(string name)
    signal cancelled
    signal dismissed

    function cancel() {
        if (_done)
            return;
        _done = true;
        field.cancelled();
    }

    function dismiss() {
        if (_done)
            return;
        _done = true;
        field.dismissed();
    }

    function begin() {
        _done = false;
        editorLoader.item?.begin();
    }

    function commit() {
        if (_done)
            return;
        const result = trimmed;
        const isValid = valid;
        editorLoader.item?.commitInputMethod();
        if (!isValid) {
            invalidHint.showNow();
            return;
        }
        if (result === name) {
            cancel();
            return;
        }
        _done = true;
        field.committed(result);
    }

    implicitWidth: editorLoader.implicitWidth
    implicitHeight: editorLoader.implicitHeight
    onActiveFocusChanged: {
        if (!activeFocus && (Window.window?.active ?? true))
            dismiss();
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

            implicitHeight: Style.buttonHeightXXS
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

        DTextEdit {
            id: multiEdit

            function begin() {
                text = field.name;
                forceActiveFocus();
                select(0, FileFormat.stemLength(field.name, field.isDir));
            }

            readonly property real desiredHeight: Math.max(Style.buttonHeightXXS, contentHeight + topPadding + bottomPadding)

            implicitHeight: field.maxHeight > 0 ? Math.min(field.maxHeight, desiredHeight) : desiredHeight
            topPadding: Style.spacingXS
            bottomPadding: Style.spacingXS
            horizontalPadding: Style.spacingS
            cornerRadius: Style.cornerRadiusS
            usePopupTransparency: false
            isError: text !== "" && !field.valid
            font.pixelSize: FileBrowserSettings.fileNamePixelSize
            wrapMode: TextEdit.WrapAtWordBoundaryOrAnywhere
            horizontalAlignment: TextEdit.AlignHCenter
            textFormat: TextEdit.PlainText
            keyForwardTargets: [multiKeyHandler]
            // Keys the field leaves unhandled must not reach the file view
            Keys.onPressed: event => event.accepted = true
            onTextEdited: {
                if (text.indexOf("\n") !== -1 || text.indexOf("\r") !== -1) {
                    const pos = cursorPosition;
                    text = text.replace(/\r?\n/g, " ");
                    cursorPosition = Math.min(pos, text.length);
                }
            }

            Item {
                id: multiKeyHandler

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
                Keys.onTabPressed: event => event.accepted = true
                Keys.onBacktabPressed: event => event.accepted = true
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

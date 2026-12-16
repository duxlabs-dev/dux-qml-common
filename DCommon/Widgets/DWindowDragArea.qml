import QtQuick

MouseArea {
    id: root

    required property var controls

    signal menuRequested(point at)

    enabled: controls !== null
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton)
            controls.tryStartMove();
    }
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            menuRequested(Qt.point(mouse.x, mouse.y));
    }
    onDoubleClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            controls.tryToggleMaximize();
    }
}

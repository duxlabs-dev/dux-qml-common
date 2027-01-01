import QtQuick
import qs.DCommon.Common

SequentialAnimation {
    id: root

    property Item target
    property real minOpacity: 0.3
    property int pulseDuration: 600

    readonly property NumberAnimation _settle: NumberAnimation {
        target: root.target
        property: "opacity"
        to: 1.0
        duration: Style.shortDuration
    }

    loops: Animation.Infinite

    NumberAnimation {
        target: root.target
        property: "opacity"
        to: root.minOpacity
        duration: root.pulseDuration
        easing.type: Easing.InOutQuad
    }
    NumberAnimation {
        target: root.target
        property: "opacity"
        to: 1.0
        duration: root.pulseDuration
        easing.type: Easing.InOutQuad
    }

    onStarted: _settle.stop()
    onStopped: if (root.target)
        _settle.restart()
}

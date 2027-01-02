pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// Ripples from the centre when a control is activated without a pointer press; its StateLayer ripples for the rest.
Item {
    id: root

    // any button type, or a row built on one; read for down, radius and clicked
    required property var control
    property color rippleColor: Style.onSurface
    property bool enableRipple: Style.enableRippleEffects
    property bool active: true
    readonly property bool down: active && (control?.enabled ?? false) && (control?.down ?? false)
    property bool sawPress: false

    anchors.fill: parent

    // clicked fires within the release, before this timer; a release outside gets no click and ends here
    onDownChanged: {
        if (down)
            sawPress = true;
        else
            stale.restart();
    }

    Timer {
        id: stale
        interval: 0
        onTriggered: root.sawPress = false
    }

    Connections {
        target: root.control
        // list rows have no canceled signal
        ignoreUnknownSignals: true
        function onClicked() {
            if (root.active && !root.sawPress) {
                ripple.active = true;
                (ripple.item as DRipple).trigger(root.width / 2, root.height / 2);
            }
            root.sawPress = false;
        }
        // a Qt.callLater on release kept a menu that this click opens from taking the keyboard
        function onCanceled() {
            root.sawPress = false;
        }
    }

    // built on the first keyboard click: every button carries this, most never need it
    Loader {
        id: ripple
        anchors.fill: parent
        active: false
        sourceComponent: DRipple {
            rippleColor: root.rippleColor
            enableRipple: root.enableRipple
            cornerRadius: root.control?.radius ?? 0
            topLeftRadius: root.control?.topLeftRadius ?? cornerRadius
            topRightRadius: root.control?.topRightRadius ?? cornerRadius
            bottomLeftRadius: root.control?.bottomLeftRadius ?? cornerRadius
            bottomRightRadius: root.control?.bottomRightRadius ?? cornerRadius
        }
    }
}

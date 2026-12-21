pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common

// Press feedback for a button or row. While pressed, a row or tile draws its surface `inset` pixels smaller on every
// side; its text and icons keep their size and place, so they stay sharp at any display scale. Buttons set `depth` to 0
// and morph their corners instead. Enter on a control that never saw a press ripples from the centre; pointer presses
// ripple through the control's StateLayer. Declare it inside the control; set `cancelled` while a drag owns the press,
// `active` to false to turn it off. A second one declared on the same control (a row built on a button that already has
// one) takes over from the first.
Item {
    id: root

    // any button type, or a row built on one; read for down, radius and clicked
    required property var control
    property color rippleColor: Style.onSurface
    property bool enableRipple: Style.enableRippleEffects
    property bool cancelled: false
    property bool active: true
    // how far the surface draws in per side while held; small controls draw in at most an eighth of their short side
    property real depth: Style.spacingXS
    readonly property real pressedInset: Math.min(depth, Math.min(control?.width ?? 0, control?.height ?? 0) / 8)
    readonly property bool animates: active && depth > 0 && !Style.reduceMotion
    // superseded() last, so it only runs while the control is down
    readonly property bool down: active && (control?.enabled ?? false) && (control?.down ?? false) && !superseded()
    readonly property bool held: animates && !cancelled && down
    property bool sawPress: false
    // the surface's inset per side; the control's background follows it, other surfaces bind to it
    property real inset: held ? pressedInset : 0

    function superseded() {
        let seen = false;
        for (const kid of control?.children ?? []) {
            if (kid === root)
                seen = true;
            else if (seen && kid.control === control && kid.pressedInset !== undefined)
                return true;
        }
        return false;
    }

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

    Behavior on inset {
        enabled: root.animates && !root.cancelled
        DAnim {
            duration: root.held ? Style.expressiveDurations.expressiveFastEffects : Style.expressiveDurations.expressiveFastSpatial
            easing.bezierCurve: root.held ? Style.expressiveCurves.expressiveFastEffects : Style.expressiveCurves.expressiveFastSpatial
        }
    }

    // Control insets shrink the background and leave the content and the layout alone. The control's own insets are
    // read before the bindings take over and added to, so a control with insets of its own doesn't jump.
    readonly property bool insetsBackground: control?.leftInset !== undefined
    property bool engaged: false
    property real baseLeft: 0
    property real baseRight: 0
    property real baseTop: 0
    property real baseBottom: 0
    onInsetChanged: {
        if (!insetsBackground)
            return;
        if (inset === 0) {
            engaged = false;
            return;
        }
        if (engaged)
            return;
        baseLeft = control.leftInset;
        baseRight = control.rightInset;
        baseTop = control.topInset;
        baseBottom = control.bottomInset;
        engaged = true;
    }
    Binding {
        target: root.control
        property: "leftInset"
        value: root.baseLeft + root.inset
        when: root.engaged
    }
    Binding {
        target: root.control
        property: "rightInset"
        value: root.baseRight + root.inset
        when: root.engaged
    }
    Binding {
        target: root.control
        property: "topInset"
        value: root.baseTop + root.inset
        when: root.engaged
    }
    Binding {
        target: root.control
        property: "bottomInset"
        value: root.baseBottom + root.inset
        when: root.engaged
    }

    Connections {
        target: root.control
        // list rows have no canceled signal
        ignoreUnknownSignals: true
        function onClicked() {
            if (root.active && !root.sawPress && !root.superseded()) {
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

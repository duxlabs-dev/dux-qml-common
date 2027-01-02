pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs.DCommon.Common
import "../Common/WheelInput.js" as WheelInput

// A wrapping wheel of whole numbers. `value` belongs to the caller: bind it and store what moved() reports.
T.Control {
    id: root

    property int from: 0
    property int to: 59
    property int value: from
    property int minimumDigits: 2
    property color backgroundColor: Style.chipSurface
    property real itemHeight: Style.scrollFieldItemHeight
    readonly property int digits: Math.max(textFor(from).length, textFor(to).length)
    readonly property int count: Math.max(0, to - from + 1)

    signal moved(int value)

    function textFor(number) {
        return (number < 0 ? "-" : "") + String(Math.abs(number)).padStart(minimumDigits, "0");
    }

    function step(delta) {
        if (count < 2)
            return;
        moved(from + ((value - from + delta) % count + count) % count);
    }

    implicitWidth: {
        if (digits <= 2)
            return Style.scrollFieldWidth;
        return digits === 3 ? Style.scrollFieldWidthMedium : Style.scrollFieldWidthLarge;
    }
    implicitHeight: Style.scrollFieldHeight
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    Accessible.role: Accessible.SpinBox
    Accessible.description: textFor(value)
    Accessible.onIncreaseAction: step(1)
    Accessible.onDecreaseAction: step(-1)
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)

    background: StyledRect {
        radius: Style.cornerRadiusL
        color: root.hovered ? Qt.tint(root.backgroundColor, Style.surfaceHover) : root.backgroundColor

        Behavior on color {
            enabled: !Style.reduceMotion
            DColorAnim {
                duration: Style.expressiveDurations.expressiveFastEffects
                easing.bezierCurve: Style.expressiveCurves.expressiveFastEffects
            }
        }

        FocusRing {
            visible: root.visualFocus
        }
    }

    contentItem: PathView {
        id: wheel

        readonly property real span: pathItemCount * root.itemHeight

        model: root.count
        currentIndex: root.value - root.from
        pathItemCount: Math.min(5, root.count)
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        snapMode: PathView.SnapOneItem
        highlightMoveDuration: Style.reduceMotion ? 0 : Style.expressiveDurations.expressiveFastSpatial
        clip: true
        interactive: root.enabled && root.count > 1
        onCurrentIndexChanged: {
            const next = root.from + currentIndex;
            if (next !== root.value)
                root.moved(next);
        }

        path: Path {
            startX: wheel.width / 2
            startY: (wheel.height - wheel.span) / 2

            PathAttribute {
                name: "emphasis"
                value: 0
            }
            PathLine {
                x: wheel.width / 2
                y: (wheel.height - root.itemHeight * 2) / 2
            }
            PathAttribute {
                name: "emphasis"
                value: 0
            }
            PathLine {
                x: wheel.width / 2
                y: wheel.height / 2
            }
            PathAttribute {
                name: "emphasis"
                value: 1
            }
            PathLine {
                x: wheel.width / 2
                y: (wheel.height + root.itemHeight * 2) / 2
            }
            PathAttribute {
                name: "emphasis"
                value: 0
            }
            PathLine {
                x: wheel.width / 2
                y: (wheel.height + wheel.span) / 2
            }
            PathAttribute {
                name: "emphasis"
                value: 0
            }
        }

        delegate: Item {
            id: option

            required property int index
            readonly property real emphasis: PathView.emphasis ?? 0

            width: wheel.width
            height: root.itemHeight

            StyledText {
                anchors.centerIn: parent
                text: root.textFor(root.from + option.index)
                font.pixelSize: Style.fontSizeDisplayLarge
                font.weight: Style.fontWeightMedium
                renderType: resolvedRenderType === Text.NativeRendering ? Text.QtRendering : resolvedRenderType
                scale: Style.scrollFieldRestScale + (1 - Style.scrollFieldRestScale) * option.emphasis
                color: root.enabled ? Style.blend(Style.outline, Style.onSurface, option.emphasis) : Style.onSurface_38
                Accessible.ignored: true
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.enabled
                cursorShape: Qt.PointingHandCursor
                onPressed: root.forceActiveFocus(Qt.MouseFocusReason)
                onClicked: root.moved(root.from + option.index)
            }
        }
    }

    WheelHandler {
        property real travel: 0

        enabled: root.enabled
        onWheel: event => {
            const result = WheelInput.verticalNotchSteps(event, travel);
            travel = result.distance;
            event.accepted = true;
            if (result.steps !== 0)
                root.step(-result.steps);
        }
    }
}

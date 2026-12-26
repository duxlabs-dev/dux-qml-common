import QtQuick
import QtQuick.Effects

// The layer.effect of a view that scrolls sideways: fades out each side that has more to scroll to.
MultiEffect {
    id: root

    required property DFlickable view
    property real radius: 0
    // Grows the layer to whole device pixels, so text keeps its sharpness at a fractional scale.
    property bool pixelAligned: false

    function edgeColor(hidden) {
        return Qt.rgba(0, 0, 0, 1 - Math.max(0, Math.min(1, hidden / view.fadeLength)));
    }

    function growth(start, end, windowSize) {
        // Qt stretches the content of a window that isn't a whole number of pixels to the next one.
        const scale = Math.round(windowSize * (Window.window.devicePixelRatio ?? Screen.devicePixelRatio)) / windowSize;
        const snap = edge => Math.round(edge * scale * 64) / 64;
        const first = Math.floor(snap(start));
        // Icons that start on half a pixel tear without this.
        const shift = snap(start) > first ? 0.01 : 0;
        return [start - (first - shift) / scale, (Math.ceil(snap(end)) - shift) / scale - end];
    }

    maskEnabled: true
    maskSource: mask
    maskThresholdMin: 0.5
    maskSpreadAtMin: 1
    paddingRect: {
        if (!pixelAligned || !Window.window)
            return Qt.rect(0, 0, 0, 0);
        // An ancestor moving the view signals nothing, so this is read again on scroll.
        void [x, y, view.contentX];
        const at = mapToItem(null, 0, 0);
        const [left, right] = growth(at.x, at.x + width, Window.width);
        const [top, bottom] = growth(at.y, at.y + height, Window.height);
        return Qt.rect(left, top, right, bottom);
    }

    Rectangle {
        id: mask

        readonly property real fadeStop: Math.min(0.5, root.view.fadeLength / Math.max(1, width))

        anchors.fill: parent
        visible: false
        layer.enabled: true
        radius: root.radius
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: root.edgeColor(root.view.contentX)
            }
            GradientStop {
                position: mask.fadeStop
                color: "black"
            }
            GradientStop {
                position: 1 - mask.fadeStop
                color: "black"
            }
            GradientStop {
                position: 1
                color: root.edgeColor(root.view.contentWidth - root.view.width - root.view.contentX)
            }
        }
    }
}

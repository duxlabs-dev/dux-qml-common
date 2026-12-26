import QtQuick

// The layer.effect of a view that scrolls sideways: fades out each side that has more to scroll to.
Item {
    id: root

    required property DFlickable view
    property Item source
    property real radius: 0
    // Grows the layer to whole device pixels, so text keeps its sharpness at a fractional scale.
    property bool pixelAligned: false
    readonly property rect layerRect: {
        if (!pixelAligned || !Window.window)
            return Qt.rect(0, 0, width, height);
        // An ancestor moving the view signals nothing, so this is read again on scroll.
        void [x, y, view.contentX];
        const at = mapToItem(null, 0, 0);
        const [left, right] = wholePixels(at.x, at.x + width, Window.width);
        const [top, bottom] = wholePixels(at.y, at.y + height, Window.height);
        return Qt.rect(left - at.x, top - at.y, right - left, bottom - top);
    }

    function wholePixels(start, end, windowSize) {
        // Qt stretches the content of a window that isn't a whole number of pixels to the next one.
        const scale = Math.round(windowSize * (Window.window.devicePixelRatio ?? Screen.devicePixelRatio)) / windowSize;
        const snap = edge => Math.round(edge * scale * 64) / 64;
        const first = Math.floor(snap(start));
        // Icons that start on half a pixel tear without this.
        const shift = snap(start) > first ? 0.01 : 0;
        return [(first - shift) / scale, (Math.ceil(snap(end)) - shift) / scale];
    }

    function fadeStrength(hidden) {
        return Math.max(0, Math.min(1, hidden / view.fadeLength));
    }

    Binding {
        target: root.view.layer
        property: "sourceRect"
        value: root.layerRect
    }

    Binding {
        target: root.view.layer
        property: "smooth"
        value: true
    }

    ShaderEffect {
        readonly property Item source: root.source
        readonly property real fadeLength: Math.max(1, Math.min(root.view.fadeLength, width / 2))
        readonly property real leftFade: root.fadeStrength(root.view.contentX)
        readonly property real rightFade: root.fadeStrength(root.view.contentWidth - root.view.width - root.view.contentX)
        readonly property real radius: root.radius
        readonly property size extent: Qt.size(width, height)

        x: root.layerRect.x
        y: root.layerRect.y
        width: root.layerRect.width
        height: root.layerRect.height
        fragmentShader: Qt.resolvedUrl("../Shaders/qsb/side_fade.frag.qsb")
    }
}

import QtQuick
import qs.DCommon.Common

Item {
    id: root

    property real value: 0
    property real actualValue: value
    property bool showActualPlaybackState: false
    property real lineWidth: 2
    property real wavelength: 20
    property real amp: 1.6
    property real phase: 0.0
    property real phaseSpeed: 1.8
    property int tickInterval: Timing.cappedTick
    property bool isPlaying: false
    property real currentAmp: isPlaying ? amp : 0
    property color trackColor: Style.onSurface_12
    property color fillColor: Style.primary
    property color playheadColor: Style.primary
    property color actualProgressColor: Style.onSurface_38
    // A round handle that takes the place of the playhead pill.
    property bool showHandle: false
    property real handleWidth: 0
    property real handleHeight: 0
    property color handleColor: "transparent"
    property real handleGap: 0
    // Below 1 the track ends at the limit and the rest is drawn in the pastLimit style ("dim" or "hatch"); a value at or past it draws unlimited.
    property real limit: 1
    property string pastLimit: "dim"
    property color hatchColor: Style.onSurface_12
    property real hatchPeriod: 0
    property real trackGap: 0
    property bool roundEnds: false
    property bool showPlayhead: true
    property bool showStopDot: false
    property color stopDotColor: fillColor
    property bool mirrored: false

    // Qt premultiplies `color` uniforms, but the shader expects straight alpha.
    function straightAlpha(c: color): vector4d {
        return Qt.vector4d(c.r, c.g, c.b, c.a);
    }

    Behavior on currentAmp {
        enabled: !Style.reduceMotion
        NumberAnimation {
            duration: Style.expressiveDurations.expressiveSlowEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Style.expressiveCurves.expressiveSlowEffects
        }
    }

    ShaderEffect {
        anchors.fill: parent
        blending: true

        readonly property real widthPx: width
        readonly property real heightPx: height
        readonly property real value: root.value
        readonly property real actualValue: root.actualValue
        readonly property real phase: root.phase
        readonly property real ampPx: root.currentAmp
        readonly property real wavelengthPx: root.wavelength
        readonly property real lineWidthPx: root.lineWidth
        readonly property real showActual: root.showActualPlaybackState ? 1.0 : 0.0
        readonly property vector4d fillColor: root.straightAlpha(root.fillColor)
        readonly property vector4d trackColor: root.straightAlpha(root.trackColor)
        readonly property vector4d playheadColor: root.straightAlpha(root.playheadColor)
        readonly property vector4d actualColor: root.straightAlpha(root.actualProgressColor)
        readonly property real showHandle: root.showHandle ? 1.0 : 0.0
        readonly property real handleWidthPx: root.handleWidth
        readonly property real handleHeightPx: root.handleHeight
        readonly property vector4d handleColor: root.straightAlpha(root.handleColor)
        readonly property real handleGapPx: root.handleGap
        readonly property real limit: root.value >= root.limit ? 1 : Math.max(0, Math.min(1, root.limit))
        readonly property real pastHatch: root.pastLimit === "hatch" ? 1.0 : 0.0
        readonly property real dimOpacity: 0.5
        readonly property vector4d hatchColor: root.straightAlpha(root.hatchColor)
        readonly property real hatchPeriodPx: root.hatchPeriod > 0 ? root.hatchPeriod : 2 * root.lineWidth
        readonly property real trackGapPx: root.trackGap
        readonly property real roundEnds: root.roundEnds ? 1.0 : 0.0
        readonly property real showPlayhead: root.showPlayhead ? 1.0 : 0.0
        readonly property real showStopDot: root.showStopDot ? 1.0 : 0.0
        readonly property vector4d stopDotColor: root.straightAlpha(root.stopDotColor)
        readonly property real mirrored: root.mirrored ? 1.0 : 0.0

        fragmentShader: Qt.resolvedUrl("../Shaders/qsb/wave_progress.frag.qsb")
    }

    signal frameTicked

    Timer {
        interval: root.tickInterval
        repeat: true
        running: !Style.reduceMotion && root.visible && root.isPlaying && (root.Window.window?.visible ?? false)
        onTriggered: {
            root.phase = (root.phase + root.phaseSpeed * interval / 1000) % (2 * Math.PI);
            root.frameTicked();
        }
    }
}

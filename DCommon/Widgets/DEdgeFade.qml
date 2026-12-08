import QtQuick
import qs.DCommon.Common

Item {
    id: root

    required property Flickable target
    property real length: Style.spacingXL
    property real topInset: 0
    property real bottomInset: 0
    property real sideInset: 0

    readonly property real pixelRatio: Window.window?.devicePixelRatio ?? Screen.devicePixelRatio
    // Where the view starts within a device pixel: the texture is filled on the window's grid.
    // An ancestor moving the view signals nothing, so this is read again on scroll, move and resize
    readonly property point phase: {
        void [target.contentY, target.x, target.y, target.width, target.height];
        const at = target.mapToItem(null, 0, 0);
        return Qt.point(within(at.x), within(at.y));
    }
    readonly property size texels: Qt.size(Math.max(1, Math.ceil(phase.x + target.width * pixelRatio - 0.01)), Math.max(1, Math.ceil(phase.y + target.height * pixelRatio - 0.01)))
    // OpenGL textures are filled upside down, which flips how an edge through pixel centres rounds
    readonly property real tie: GraphicsInfo.api === GraphicsInfo.OpenGL ? 0.01 / pixelRatio : 0
    readonly property real sigma: length * pixelRatio * 0.2
    readonly property real topStrength: Math.min(1, Math.max(0, (target.contentY - target.originY) / length))
    readonly property real bottomStrength: Math.min(1, Math.max(0, (target.originY + target.contentHeight - target.height - target.contentY) / length))
    readonly property vector2d strength: foot - head < 2 ? Qt.vector2d(0, 0) : Qt.vector2d(topStrength, bottomStrength)
    readonly property real side: Math.floor(phase.x + sideInset * pixelRatio)
    readonly property real head: Math.floor(phase.y + topInset * pixelRatio)
    readonly property real foot: Math.ceil(phase.y + (target.height - bottomInset) * pixelRatio - 0.01)
    readonly property real rows: Math.max(1, Math.min(Math.round(length * pixelRatio), Math.floor((foot - head) / 2)))
    readonly property vector4d band: Qt.vector4d(side, head, foot - rows, rows)

    function within(position) {
        const pixels = Math.round(position * pixelRatio * 64) / 64;
        return pixels - Math.floor(pixels);
    }

    ShaderEffectSource {
        id: content

        sourceItem: root.target.contentItem
        sourceRect: Qt.rect(root.target.contentX + picture.x, root.target.contentY + picture.y - root.tie, picture.width, picture.height)
        textureSize: root.texels
        // Without a working shader the content stays as it is
        hideSource: GraphicsInfo.api !== GraphicsInfo.Software && picture.status !== ShaderEffect.Error
        visible: false
    }

    // Both bands blurred down their columns; the picture blurs them along their rows
    ShaderEffect {
        id: bands

        readonly property ShaderEffectSource source: content
        readonly property ShaderEffectSource soft: content
        readonly property real columns: 1
        readonly property real sigma: root.sigma
        readonly property size texels: root.texels
        readonly property vector2d strength: root.strength
        readonly property vector4d band: root.band

        width: picture.width - 2 * root.side / root.pixelRatio
        height: 2 * root.rows / root.pixelRatio
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(root.texels.width - 2 * root.side, 2 * root.rows)
        fragmentShader: picture.fragmentShader
    }

    ShaderEffect {
        id: picture

        readonly property ShaderEffectSource source: content
        readonly property ShaderEffect soft: bands
        readonly property real columns: 0
        readonly property real sigma: root.sigma
        readonly property size texels: root.texels
        readonly property vector2d strength: root.strength
        readonly property vector4d band: root.band

        x: -root.phase.x / root.pixelRatio
        y: -root.phase.y / root.pixelRatio
        width: root.texels.width / root.pixelRatio
        height: root.texels.height / root.pixelRatio
        fragmentShader: Qt.resolvedUrl("../Shaders/qsb/edge_blur.frag.qsb")
    }
}

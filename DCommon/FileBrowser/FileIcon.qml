pragma ComponentBehavior: Bound

import QtQuick
import qs.DCommon.Common
import qs.DCommon.Widgets

Item {
    id: root

    property string iconName: ""
    property string iconOverride: ""
    property string glyph: ""
    property bool preferGlyph: false
    property bool filled: false
    property string thumbnail: ""
    property int size: Style.iconSize
    property color color: Style.surfaceText
    property color tint: "transparent"
    property bool asynchronous: true

    readonly property string themeIconPath: Paths.resolveIconPath(iconOverride) || (glyph !== "" || preferGlyph ? "" : Paths.resolveIconPath(iconName))
    readonly property real devicePixelRatio: Window.window?.devicePixelRatio ?? Screen.devicePixelRatio
    readonly property int rasterSize: Style.iconRasterSize(size * devicePixelRatio)

    implicitWidth: size
    implicitHeight: size

    Loader {
        anchors.fill: parent
        active: root.thumbnail !== ""
        sourceComponent: Image {
            source: FilePaths.toFileUrl(root.thumbnail)
            sourceSize.width: root.rasterSize
            sourceSize.height: root.rasterSize
            fillMode: Image.PreserveAspectFit
            asynchronous: root.asynchronous
            cache: true
            smooth: true
        }
    }

    Loader {
        anchors.fill: parent
        active: root.thumbnail === "" && root.themeIconPath !== ""
        sourceComponent: DSVGIcon {
            source: root.themeIconPath
            size: root.size
            colorOverride: root.tint
            asynchronous: root.asynchronous
        }
    }

    Loader {
        anchors.centerIn: parent
        active: root.thumbnail === "" && root.themeIconPath === ""
        sourceComponent: DIcon {
            name: root.glyph !== "" ? root.glyph : FileFormat.glyphFor(root.iconName)
            size: root.size
            filled: root.filled
            color: root.tint.a > 0 ? root.tint : root.color
        }
    }
}

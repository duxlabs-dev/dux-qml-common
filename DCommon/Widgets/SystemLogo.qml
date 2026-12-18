import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.DCommon.Common
import qs.DCommon.Widgets

Item {
    id: root

    property string colorOverride: ""
    property real brightnessOverride: 0.5
    property real contrastOverride: 1
    property real loadScale: 1

    readonly property bool hasColorOverride: colorOverride !== ""

    property bool useNerdFont: false
    property string nerdFontIcon: ""
    property string themeLogo: ""
    property real visualCenterDrop: 0
    readonly property real visualCenterLift: Math.round(height * visualCenterDrop * Screen.devicePixelRatio) / Screen.devicePixelRatio

    IconImage {
        id: iconImage
        anchors.fill: parent
        anchors.topMargin: -root.visualCenterLift
        anchors.bottomMargin: root.visualCenterLift
        visible: !root.useNerdFont
        source: Paths.themeIconUrl(root.themeLogo)
        backer.sourceSize: {
            const size = root.loadScale > 1 ? Paths.iconSourceSize(iconImage.source, iconImage.actualSize, Screen.devicePixelRatio, root.loadScale) : Paths.iconLoadSize(iconImage.source, iconImage.actualSize, Screen.devicePixelRatio);
            return Qt.size(size, size);
        }

        smooth: true
        asynchronous: true
        layer.enabled: hasColorOverride
        layer.textureSize: root.loadScale > 1 ? Qt.size(Math.ceil(width * root.loadScale * Screen.devicePixelRatio), Math.ceil(height * root.loadScale * Screen.devicePixelRatio)) : Qt.size(0, 0)

        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: colorOverride
            brightness: brightnessOverride
            contrast: contrastOverride
        }
    }

    DNFIcon {
        id: nfIcon
        anchors.centerIn: parent
        visible: root.useNerdFont
        name: root.nerdFontIcon
        size: Math.min(root.width, root.height)
        smoothTransform: root.loadScale > 1
        color: hasColorOverride ? colorOverride : Style.surfaceText
    }

    Component.onCompleted: {
        Proc.runCommand(null, ["sh", "-c", ". /etc/os-release && echo $ID"], (output, exitCode) => {
            if (!root || exitCode !== 0 || !output)
                return;
            const distroId = output.trim();
            if (!distroId)
                return;
            const supportedDistroNFs = ["debian", "arch", "archcraft", "fedora", "freebsd", "nixos", "ubuntu", "linuxmint", "guix", "gentoo", "endeavouros", "manjaro", "opensuse", "void"];
            if (supportedDistroNFs.includes(distroId)) {
                if (!root)
                    return;
                root.useNerdFont = true;
                root.nerdFontIcon = distroId;
                return;
            }
            if (distroId === "aerynos") {
                // The triangle fills its canvas edge to edge, so its centre sits below the canvas centre.
                root.visualCenterDrop = 0.144;
                iconImage.source = "file:///usr/share/icons/aerynos-logo-dark.svg";
                return;
            }

            Proc.runCommand(null, ["sh", "-c", ". /etc/os-release && echo $LOGO"], (logoOutput, logoExitCode) => {
                if (!root || !iconImage || logoExitCode !== 0 || !logoOutput)
                    return;
                const logo = logoOutput.trim();
                if (!logo)
                    return;
                if (logo === "cachyos") {
                    iconImage.source = "file:///usr/share/icons/cachyos.svg";
                    return;
                }
                if (logo === "guix-icon") {
                    iconImage.source = "file:///run/current-system/profile/share/icons/hicolor/scalable/apps/guix-icon.svg";
                    return;
                }
                if (logo === "zirconium") {
                    iconImage.source = "file:///usr/share/zirconium/pixmaps/logo-z.svg";
                    return;
                }
                root.themeLogo = logo;
            }, 0);
        }, 0);
    }
}

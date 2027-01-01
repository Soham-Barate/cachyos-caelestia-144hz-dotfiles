import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.effects
import qs.services
import qs.utils

Item {
    id: root

    implicitWidth: Math.round(Tokens.font.body.large.pointSize * 1.8)
    implicitHeight: Math.round(Tokens.font.body.large.pointSize * 1.8)

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const screenState = ShellState.forActive();
            screenState.launcher = !screenState.launcher;
        }
    }

    Loader {
        id: logoLoader
        asynchronous: true
        anchors.centerIn: parent
        sourceComponent: SysInfo.isDefaultLogo ? caelestiaLogo : distroIcon

        // Smooth CachyOS-style hover lift + tilt + click bounce (0% idle CPU/GPU cost)
        scale: mouseArea.pressed ? 0.88 : mouseArea.containsMouse ? 1.18 : 1.0
        rotation: mouseArea.containsMouse ? 360 : 0

        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutBack
                easing.overshoot: 1.4
            }
        }

        Behavior on rotation {
            NumberAnimation {
                duration: 550
                easing.type: Easing.OutCubic
            }
        }
    }

    Component {
        id: caelestiaLogo

        Logo {
            implicitWidth: Math.round(Tokens.font.body.large.pointSize * 2.0)
            implicitHeight: Math.round(Tokens.font.body.large.pointSize * 2.0)
        }
    }

    Component {
        id: distroIcon

        ColouredIcon {
            source: SysInfo.osLogo
            implicitSize: Math.round(Tokens.font.body.large.pointSize * 1.8)
            colour: Colours.palette.tertiary
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.State
import qs.components
import qs.components.containers
import qs.components.effects
import qs.services
import qs.modules.bar

StyledWindow {
    id: root

    readonly property alias bar: bar
    readonly property alias interactionWrapper: interactions
    readonly property alias panelBlobs: blobs

    readonly property ScreenState screenState: ShellState.forScreen(screen)

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property HyprlandWorkspace specialWs: Hypr.specialWorkspaceFor(monitor)
    readonly property bool hasFullscreenOnNormalWs: Hypr.hasFullscreenWindowOnWs(monitor?.activeWorkspace)
    readonly property bool hasFullscreen: Hypr.hasFullscreenWindow(monitor)

    property real fsTransitionProg: hasFullscreen ? 1 : 0
    readonly property real sdfBorderOffset: 2 * fsTransitionProg // SDFs joins are not exact, so offset by 2px to ensure nothing shows
    readonly property real borderThickness: contentItem.Config.border.thickness * (1 - fsTransitionProg)
    readonly property real roundingScale: (RuntimeState.gameMode && GlobalConfig.utilities.gameMode.options["decoration:rounding"] === 0 ? 0 : 1) * (1 - fsTransitionProg)
    readonly property real shadowOpacity: 0
    readonly property real borderLayoutThickness: hasFullscreen ? 0 : contentItem.Config.border.thickness
    readonly property bool panelsAboveToplevels: !hasFullscreen || WlrLayershell.layer === WlrLayer.Overlay

    property color surfaceColour: Qt.tint(Colours.tPalette.surfaceContainer, Qt.alpha(Colours.palette.primaryContainer, 0.45))

    readonly property int dragMaskPadding: {
        if (focusGrab.active || panels.popouts.isDetached)
            return 0;

        if (specialWs || monitor?.activeWorkspace?.toplevels.values.length > 0)
            return 0;

        const thresholds = [];
        for (const panel of ["dashboard", "launcher", "session", "sidebar"])
            if (contentItem.Config[panel].enabled)
                thresholds.push(contentItem.Config[panel].dragThreshold);
        return Math.max(...thresholds);
    }

    onHasFullscreenChanged: {
        screenState.launcher = false;
        screenState.session = false;
        screenState.dashboard = false;
        panels.popouts.close();
    }

    name: "drawers"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: (fsTransitionProg > 0 && contentItem.Config.general.showOverFullscreen) || (specialWs && hasFullscreenOnNormalWs) ? WlrLayer.Overlay : WlrLayer.Overlay
    WlrLayershell.keyboardFocus: screenState.launcher || screenState.session ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: hasFullscreen ? emptyRegion : regions

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    Behavior on fsTransitionProg {
        Anim {}
    }

    Behavior on surfaceColour {
        CAnim {}
    }

    Region {
        id: emptyRegion

        x: panels.notifications.x + bar.implicitWidth
        y: panels.notifications.y + root.borderThickness
        width: panels.notifications.width
        height: panels.notifications.height

        Region {
            x: root.width - width
            y: panels.osdWrapper.y + root.borderThickness
            width: panels.osdWrapper.width * (1 - panels.osd.offsetScale) + root.borderThickness
            height: panels.osd.height
        }
    }

    Regions {
        id: regions

        bar: bar
        panels: panels
        win: root
    }

    HyprlandFocusGrab {
        id: focusGrab

        active: {
            const s = root.screenState;
            const conf = root.contentItem.Config;
            if ((s.launcher && conf.launcher.enabled) || (s.session && conf.session.enabled) || (s.sidebar && conf.sidebar.enabled))
                return true;
            if (!conf.dashboard.showOnHover && s.dashboard && conf.dashboard.enabled)
                return true;
            if (panels.popouts.currentName.startsWith("traymenu") && (panels.popouts.current as StackView)?.depth > 1)
                return true;
            return false;
        }
        windows: [root]
        onCleared: {
            root.screenState.launcher = false;
            root.screenState.session = false;
            root.screenState.sidebar = false;
            root.screenState.dashboard = false;
            panels.popouts.hasCurrent = false;
            bar.closeTray();
        }
    }

    StyledRect {
        anchors.fill: parent
        opacity: (root.screenState.session && Config.session.enabled) || panels.popouts.detachedMode !== "" ? 0.5 : 0
        color: "black"

        Behavior on opacity {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.surfaceColour.a
        layer.enabled: false

        PanelBlobs {
            id: blobs

            anchors.fill: parent
            panels: panels
            bar: bar
            color: root.surfaceColour
            smoothing: root.contentItem.Config.border.smoothing
            deformScale: Config.appearance.deformScale
            borderThickness: root.borderThickness
            borderRounding: Config.border.rounding * root.roundingScale
            sdfBorderOffset: root.sdfBorderOffset
        }

        // Crisp 4 inner desktop-frame corner fillets (zero-cost replacement when border.smoothing = 0)
        Item {
            id: innerFrameCorners
            anchors.fill: parent
            visible: !root.hasFullscreen && root.borderThickness > 0
            readonly property real r: 18

            // Top-left (where top thin border meets left bar)
            Canvas {
                x: bar.implicitWidth
                y: root.borderThickness
                width: innerFrameCorners.r
                height: innerFrameCorners.r
                property color col: root.surfaceColour
                onColChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.fillStyle = col;
                    ctx.beginPath();
                    ctx.moveTo(0, 0);
                    ctx.lineTo(width, 0);
                    ctx.arc(width, height, width, -Math.PI / 2, Math.PI, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }
            // Top-right
            Canvas {
                x: parent.width - root.borderThickness - innerFrameCorners.r
                y: root.borderThickness
                width: innerFrameCorners.r
                height: innerFrameCorners.r
                property color col: root.surfaceColour
                onColChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.fillStyle = col;
                    ctx.beginPath();
                    ctx.moveTo(width, 0);
                    ctx.lineTo(0, 0);
                    ctx.arc(0, height, width, -Math.PI / 2, 0, false);
                    ctx.closePath();
                    ctx.fill();
                }
            }
            // Bottom-left (where bottom thin border meets left bar)
            Canvas {
                x: bar.implicitWidth
                y: parent.height - root.borderThickness - innerFrameCorners.r
                width: innerFrameCorners.r
                height: innerFrameCorners.r
                property color col: root.surfaceColour
                onColChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.fillStyle = col;
                    ctx.beginPath();
                    ctx.moveTo(0, height);
                    ctx.lineTo(width, height);
                    ctx.arc(width, 0, width, Math.PI / 2, Math.PI, false);
                    ctx.closePath();
                    ctx.fill();
                }
            }
            // Bottom-right
            Canvas {
                x: parent.width - root.borderThickness - innerFrameCorners.r
                y: parent.height - root.borderThickness - innerFrameCorners.r
                width: innerFrameCorners.r
                height: innerFrameCorners.r
                property color col: root.surfaceColour
                onColChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    ctx.fillStyle = col;
                    ctx.beginPath();
                    ctx.moveTo(width, height);
                    ctx.lineTo(0, height);
                    ctx.arc(0, 0, width, Math.PI / 2, 0, true);
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }
    }

    Interactions {
        id: interactions

        screen: root.screen
        popouts: panels.popouts
        screenState: root.screenState
        panels: panels
        bar: bar
        borderThickness: root.borderLayoutThickness
        fullscreen: root.hasFullscreen

        Panels {
            id: panels

            screen: root.screen
            screenState: root.screenState
            bar: bar
            borderThickness: root.borderThickness
            fullscreen: root.hasFullscreen

            utilities.horizontalStretch: (blobs.sidebar.rawDeformMatrix.m11 - 1) / 2 + 1
            utilities.deformMatrix: blobs.utilities.rawDeformMatrix

            dashboard.transform: Matrix4x4 {
                matrix: blobs.dashboard.deformMatrix
            }
            launcher.transform: Matrix4x4 {
                matrix: blobs.launcher.deformMatrix
            }
            session.transform: Matrix4x4 {
                matrix: blobs.session.deformMatrix
            }
            sidebar.transform: Matrix4x4 {
                matrix: blobs.sidebar.deformMatrix
            }
            osd.transform: Matrix4x4 {
                matrix: blobs.osd.deformMatrix
            }
            notifications.transform: Matrix4x4 {
                matrix: blobs.notifications.deformMatrix
            }
            utilities.transform: Matrix4x4 {
                matrix: blobs.utilities.deformMatrix
            }
            popouts.transform: Matrix4x4 {
                matrix: blobs.popouts.deformMatrix
            }
        }

        BarWrapper {
            id: bar

            anchors.top: parent.top
            anchors.bottom: parent.bottom

            screen: root.screen
            screenState: root.screenState
            popouts: panels.popouts

            fullscreen: root.hasFullscreen
        }
    }

    InvertedCorners {
        anchors.fill: parent
        radius: Config.border.screenRounding * root.roundingScale
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "rootWindow"
        component: root
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "interactionWrapper"
        component: interactions
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "bar"
        component: bar
    }

    ShellState.ComponentRef {
        screen: root.screen
        slot: "panels"
        component: panels
    }
}

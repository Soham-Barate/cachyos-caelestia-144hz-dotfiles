pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import Caelestia.Services
import qs.components
import qs.components.controls

StyledRect {
    id: root

    required property var props
    required property ScreenState screenState
    readonly property real nonAnimHeight: btnLayout.implicitHeight + listOrControls.implicitHeight + layout.spacing + layout.anchors.margins * 2

    implicitHeight: layout.implicitHeight + layout.anchors.margins * 2

    radius: Tokens.rounding.large
    color: Colours.tPalette.surfaceContainer

    readonly property bool isRecRunning: cliRunning || Recorder.running
    readonly property bool isRecPaused: cliPaused || Recorder.paused
    property bool cliRunning: false
    property bool cliPaused: false
    property int cliElapsed: 0

    function startCliRecord(args: list<string>): void {
        cliRunning = true;
        cliPaused = false;
        cliElapsed = 0;
        Quickshell.execDetached(["caelestia", "record", ...args]);
    }

    function stopCliRecord(): void {
        Quickshell.execDetached(["caelestia", "record"]);
        cliRunning = false;
        cliPaused = false;
        cliElapsed = 0;
    }

    function toggleCliPause(): void {
        Quickshell.execDetached(["caelestia", "record", "-p"]);
        cliPaused = !cliPaused;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.cliRunning && !root.cliPaused
        onTriggered: root.cliElapsed += 1
    }

    Process {
        id: recCheckProc
        command: ["sh", "-c", "pgrep -x gpu-screen-recorder >/dev/null || pgrep -f 'gpu-screen-recorder' >/dev/null"]
        onExited: (code) => {
            if (code !== 0 && root.cliRunning && root.cliElapsed > 2) {
                root.cliRunning = false;
                root.cliPaused = false;
                root.cliElapsed = 0;
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.cliRunning
        onTriggered: recCheckProc.running = true
    }

    ServiceRef {
        service: Recorder
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.medium

        RowLayout {
            id: btnLayout

            spacing: Tokens.spacing.medium

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: {
                    const h = icon.implicitHeight + Tokens.padding.small * 2;
                    return h - (h % 2);
                }

                radius: Tokens.rounding.full
                color: root.isRecRunning ? Colours.palette.secondary : Colours.palette.secondaryContainer

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    text: "screen_record"
                    color: root.isRecRunning ? Colours.palette.onSecondary : Colours.palette.onSecondaryContainer
                    fontStyle: Tokens.font.icon.large
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Screen recorder")
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.isRecPaused ? Tr.trCtx("Paused", "recorder state") : root.isRecRunning ? Tr.trCtx("Running...", "recorder state") : Tr.trCtx("Ready", "recorder state")
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                    animate: true
                }
            }

            IconButton {
                icon: "screenshot_region"
                type: IconButton.Tonal
                onClicked: {
                    root.screenState.utilities = false;
                    Quickshell.execDetached(["sh", "-c", "sleep 0.15; dir=\"$HOME/Pictures/Screenshots\"; mkdir -p \"$dir\"; g=\"$(slurp)\" || exit 0; f=\"$dir/$(date +%Y-%m-%d_%H-%M-%S).png\"; grim -g \"$g\" \"$f\" && wl-copy < \"$f\" && notify-send 'Screenshot saved' \"$f\""]);
                }
            }

            SplitButton {
                disabled: root.isRecRunning || Recorder.starting || Recorder.stopping

                active: menuItems.find(m => root.props.recordingMode === m.icon + m.text) ?? menuItems[0]
                menu.onItemSelected: item => root.props.recordingMode = item.icon + item.text

                menuItems: [
                    MenuItem {
                        icon: "fullscreen"
                        text: Tr.tr("Record fullscreen")
                        activeText: Tr.trCtx("Fullscreen", "recording mode")
                        onClicked: root.startCliRecord([])
                    },
                    MenuItem {
                        icon: "screenshot_region"
                        text: Tr.tr("Record region")
                        activeText: Tr.trCtx("Region", "recording mode")
                        onClicked: root.startCliRecord(["-r"])
                    },
                    MenuItem {
                        icon: "select_to_speak"
                        text: Tr.tr("Record fullscreen with sound")
                        activeText: Tr.trCtx("Fullscreen", "recording mode")
                        onClicked: root.startCliRecord(["-s"])
                    },
                    MenuItem {
                        icon: "volume_up"
                        text: Tr.tr("Record region with sound")
                        activeText: Tr.trCtx("Region", "recording mode")
                        onClicked: root.startCliRecord(["-r", "-s"])
                    }
                ]
            }
        }

        Loader {
            id: listOrControls

            property bool running: root.isRecRunning

            asynchronous: true
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            sourceComponent: running ? recordingControls : recordingList
            clip: Layout.preferredHeight < implicitHeight

            Behavior on Layout.preferredHeight {
                id: locHeightAnim

                enabled: false

                Anim {}
            }

            Behavior on running {
                SequentialAnimation {
                    Anim {
                        target: listOrControls
                        property: "opacity"
                        to: 0
                        type: Anim.DefaultEffects
                    }
                    PropertyAction {
                        target: locHeightAnim
                        property: "enabled"
                        value: true
                    }
                    PropertyAction {}
                    ParallelAnimation {
                        SequentialAnimation {
                            PauseAnimation {
                                duration: 100
                            }
                            PropertyAction {
                                target: locHeightAnim
                                property: "enabled"
                                value: false
                            }
                        }
                        Anim {
                            target: listOrControls
                            property: "opacity"
                            to: 1
                            type: Anim.SlowEffects
                        }
                    }
                }
            }
        }
    }

    Component {
        id: recordingList

        RecordingList {
            props: root.props
            screenState: root.screenState
        }
    }

    Component {
        id: recordingControls

        RowLayout {
            spacing: Tokens.spacing.medium

            StyledRect {
                radius: Tokens.rounding.full
                color: root.isRecPaused ? Colours.palette.tertiary : Colours.palette.error

                implicitWidth: recText.implicitWidth + Tokens.padding.medium * 2
                implicitHeight: recText.implicitHeight + Tokens.padding.large

                StyledText {
                    id: recText

                    anchors.centerIn: parent
                    animate: true
                    text: root.isRecPaused ? Tr.trCtx("PAUSED", "recording status") : Tr.trCtx("REC", "recording status")
                    color: root.isRecPaused ? Colours.palette.onTertiary : Colours.palette.onError
                    font: Tokens.font.mono.small
                }

                Behavior on implicitWidth {
                    Anim {}
                }

                SequentialAnimation on opacity {
                    running: !root.isRecPaused
                    alwaysRunToEnd: true
                    loops: Animation.Infinite

                    Anim {
                        from: 1
                        to: 0
                        duration: Tokens.anim.durations.large
                        easing: Tokens.anim.emphasizedAccel
                    }
                    Anim {
                        from: 0
                        to: 1
                        duration: Tokens.anim.durations.extraLarge
                        easing: Tokens.anim.emphasizedDecel
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: {
                    const elapsed = root.cliRunning ? root.cliElapsed : Recorder.elapsed;

                    const hours = Math.floor(elapsed / 3600);
                    const mins = Math.floor((elapsed % 3600) / 60);
                    const secs = Math.floor(elapsed % 60).toString().padStart(2, "0");

                    let time;
                    if (hours > 0)
                        time = `${hours}:${mins.toString().padStart(2, "0")}:${secs}`;
                    else
                        time = `${mins}:${secs}`;

                    // TRANSLATORS: %1 = elapsed recording duration, e.g. 01:23
                    return Tr.tr("Recording for %1").arg(time);
                }
                font: Tokens.font.body.medium
                elide: Text.ElideMiddle
            }

            ButtonRow {
                spacing: Tokens.spacing.extraSmall

                IconButton {
                    shapeMorph: true
                    isRound: true
                    label.animate: true
                    icon: root.isRecPaused ? "play_arrow" : "pause"
                    isToggle: true
                    checked: root.isRecPaused
                    type: IconButton.Tonal
                    font: Tokens.font.icon.medium
                    onClicked: {
                        if (root.cliRunning)
                            root.toggleCliPause();
                        else
                            Recorder.togglePause();
                        internalChecked = root.isRecPaused;
                    }

                    implicitWidth: {
                        // Ensure even size so icon is centered properly
                        const h = label.implicitHeight + Tokens.padding.large * 2;
                        if (h % 2 !== 0)
                            return h + 1;
                        return h;
                    }
                }

                IconButton {
                    shapeMorph: true
                    isRound: true
                    icon: "stop"
                    inactiveColour: Colours.palette.error
                    inactiveOnColour: Colours.palette.onError
                    font: Tokens.font.icon.medium
                    onClicked: {
                        if (root.cliRunning)
                            root.stopCliRecord();
                        else
                            Recorder.stopRecording();
                    }

                    implicitWidth: {
                        // Ensure even size so icon is centered properly
                        const h = label.implicitHeight + Tokens.padding.large * 2;
                        if (h % 2 !== 0)
                            return h + 1;
                        return h;
                    }
                }
            }
        }
    }
}

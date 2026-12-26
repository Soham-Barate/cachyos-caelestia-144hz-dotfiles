import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

// On-demand native Quickshell thumbnail wallpaper picker for Caelestia.
// Triggered by SUPER + SHIFT + W (~/.local/bin/caelestia-wall-picker).
// Uses zero background RAM/CPU when closed; exits immediately on select or Escape.
ShellRoot {
    id: root

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string wallsDir: homeDir + "/Pictures/Wallpapers"
    readonly property string schemePath: (Quickshell.env("XDG_STATE_HOME") || (homeDir + "/.local/state")) + "/caelestia/scheme.json"

    property color cBg: "#0d0f12"
    property color cCard: "#161a20"
    property color cCardHover: "#222832"
    property color cText: "#e6e8ec"
    property color cSubtext: "#98a0ae"
    property color cAccent: "#7ce0f9"
    property color cBorder: "#2a303c"

    property var allWalls: []
    property string filterText: ""
    property string selectedCategory: "all"
    property string currentWall: ""

    readonly property var filteredWalls: {
        const q = filterText.trim().toLowerCase();
        return allWalls.filter(item => {
            if (selectedCategory !== "all" && item.category !== selectedCategory)
                return false;
            if (q.length > 0 && !item.name.toLowerCase().includes(q) && !item.category.toLowerCase().includes(q))
                return false;
            return true;
        });
    }

    function applyWallpaper(path) {
        Quickshell.execDetached(["caelestia", "shell", "wallpaper", "set", path]);
        Qt.quit();
    }

    FileView {
        path: root.schemePath
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                const c = data.colours || {};
                if (c.surface) root.cBg = "#" + c.surface;
                if (c.surfaceContainer) root.cCard = "#" + c.surfaceContainer;
                if (c.surfaceContainerHigh) root.cCardHover = "#" + c.surfaceContainerHigh;
                if (c.onSurface) root.cText = "#" + c.onSurface;
                if (c.onSurfaceVariant) root.cSubtext = "#" + c.onSurfaceVariant;
                if (c.primary) root.cAccent = "#" + c.primary;
                if (c.outlineVariant) root.cBorder = "#" + c.outlineVariant;
            } catch (e) {}
        }
    }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || (root.homeDir + "/.local/state")) + "/caelestia/wallpaper/path.txt"
        printErrors: false
        onLoaded: root.currentWall = text().trim()
    }

    Process {
        id: listProc
        running: true
        command: [
            "find", "-L", root.wallsDir, "-type", "f",
            "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(l => l.length > 0).sort();
                const prefix = root.wallsDir + "/";
                const items = lines.map(p => {
                    const rel = p.startsWith(prefix) ? p.slice(prefix.length) : p;
                    const slash = rel.indexOf("/");
                    const cat = slash >= 0 ? rel.slice(0, slash) : "custom";
                    const name = slash >= 0 ? rel.slice(slash + 1) : rel;
                    return { path: p, name: name, category: cat };
                });
                root.allWalls = items;
            }
        }
    }

    FloatingWindow {
        id: win
        title: "Caelestia Wallpaper Picker"
        implicitWidth: 1100
        implicitHeight: 680
        color: root.cBg
        visible: true

        Shortcut {
            sequence: "Escape"
            onActivated: Qt.quit()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "Wallpapers"
                    color: root.cText
                    font.pixelSize: 20
                    font.bold: true
                }

                Text {
                    text: root.filteredWalls.length + " available"
                    color: root.cSubtext
                    font.pixelSize: 13
                }

                Item { Layout.fillWidth: true }

                Repeater {
                    model: ["all", "custom", "kde-next", "cachyos"]
                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool active: root.selectedCategory === modelData
                        implicitWidth: catLabel.implicitWidth + 22
                        implicitHeight: 30
                        radius: 15
                        color: active ? root.cAccent : (catMouse.containsMouse ? root.cCardHover : root.cCard)
                        border.color: active ? root.cAccent : root.cBorder
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: catLabel
                            anchors.centerIn: parent
                            text: modelData === "all" ? "All" : (modelData === "kde-next" ? "KDE Next" : (modelData === "cachyos" ? "CachyOS" : "Custom"))
                            color: active ? "#000000" : root.cText
                            font.pixelSize: 12
                            font.bold: active
                        }

                        MouseArea {
                            id: catMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedCategory = modelData
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 40
                radius: 12
                color: root.cCard
                border.color: searchInput.activeFocus ? root.cAccent : root.cBorder
                border.width: 1

                TextField {
                    id: searchInput
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    placeholderText: "Search wallpapers...  (Enter to apply first, Esc to close)"
                    placeholderTextColor: root.cSubtext
                    color: root.cText
                    font.pixelSize: 14
                    background: null
                    focus: true
                    onTextChanged: root.filterText = text
                    onAccepted: {
                        if (root.filteredWalls.length > 0)
                            root.applyWallpaper(root.filteredWalls[0].path);
                    }
                }
            }

            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: Math.floor(width / 4)
                cellHeight: 176
                model: root.filteredWalls
                cacheBuffer: 360

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                delegate: Item {
                    required property var modelData
                    width: grid.cellWidth
                    height: grid.cellHeight

                    readonly property bool isCurrent: modelData.path === root.currentWall

                    Rectangle {
                        id: card
                        anchors.fill: parent
                        anchors.margins: 6
                        radius: 12
                        color: mouse.containsMouse ? root.cCardHover : root.cCard
                        border.color: isCurrent ? root.cAccent : (mouse.containsMouse ? root.cAccent : root.cBorder)
                        border.width: isCurrent ? 2 : 1
                        scale: mouse.containsMouse ? 1.025 : 1.0

                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 8
                                color: "#000000"
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + modelData.path
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    sourceSize: Qt.size(320, 180)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name
                                color: isCurrent ? root.cAccent : root.cText
                                font.pixelSize: 11
                                elide: Text.ElideMiddle
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyWallpaper(modelData.path)
                        }
                    }
                }
            }
        }
    }
}

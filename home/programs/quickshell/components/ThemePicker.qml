pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../"

Scope {
    id: root

    property bool open: false
    property var themes: []
    property string current: ""
    // Snapshotted on toggle: focus-follows-mouse would otherwise move the
    // layer to another output while the picker is open.
    property var targetScreen: null

    // Colors.qml starts out transparent until colors.json has been read, which
    // would leave the panel invisible on a fresh login.
    function themed(color: string, fallback: string): color {
        return color === "transparent" ? fallback : color;
    }
    readonly property color surface: themed(Colors.md3.surface, "#1e1e2e")
    readonly property color card: themed(Colors.md3.surface_container, "#313244")
    readonly property color cardSelected: themed(Colors.md3.surface_container_highest, "#45475a")
    readonly property color accent: themed(Colors.md3.primary, "#89b4fa")
    readonly property color text: themed(Colors.md3.on_surface, "#cdd6f4")
    readonly property color textMuted: themed(Colors.md3.on_surface_variant, "#a6adc8")

    readonly property string home: Quickshell.env("HOME")

    function pick(name: string): void {
        applyProc.command = ["theme-switch", "apply", name];
        applyProc.running = true;
        open = false;
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            if (!root.open) {
                root.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null;
                themesFile.reload();
                currentFile.reload();
            }
            root.open = !root.open;
        }
    }

    // Theme names are dynamic, so the manifest is parsed by hand instead of
    // going through a JsonAdapter.
    FileView {
        id: themesFile

        path: root.home + "/.config/theme/themes.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const manifest = JSON.parse(text());
                root.themes = Object.keys(manifest).sort().map(name => ({
                    name: name,
                    primary: manifest[name].primary
                }));
            } catch (e) {
                console.warn("ThemePicker: invalid themes.json, keeping previous list:", e);
            }
        }
        onLoadFailed: error => console.warn("ThemePicker: could not read themes.json:", error)
    }

    FileView {
        id: currentFile

        path: root.home + "/.local/state/theme/current"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.current = text().trim()
        onLoadFailed: error => {
            console.warn("ThemePicker: could not read theme state:", error);
            root.current = "";
        }
    }

    Process {
        id: applyProc
    }

    // Loading the window only while open frees the thumbnails between uses.
    LazyLoader {
        active: root.open

        PanelWindow {
            id: win

            readonly property real cellWidth: 300
            readonly property real cellHeight: 214
            readonly property real padding: 20
            readonly property real screenWidth: screen?.width ?? width
            readonly property int columns: Math.max(1, Math.min(root.themes.length, 4, Math.floor((screenWidth * 0.85 - 2 * padding) / cellWidth)))
            readonly property int rows: Math.max(1, Math.ceil(root.themes.length / columns))

            screen: root.targetScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "theme-picker"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Colors.md3.scrim, 0.6)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.open = false
                }
            }

            Rectangle {
                id: panel

                anchors.centerIn: parent
                width: win.columns * win.cellWidth + 2 * win.padding
                height: Math.min(win.rows * win.cellHeight, win.height * 0.8) + header.height + 3 * win.padding
                color: root.surface
                radius: 12

                // Keeps clicks on the panel from reaching the dismiss area behind it.
                MouseArea {
                    anchors.fill: parent
                }

                Item {
                    id: header

                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: win.padding
                    }
                    height: title.implicitHeight

                    Text {
                        id: title

                        text: "Themes"
                        color: root.accent
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 16
                            bold: true
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "hjkl move   enter apply   esc close"
                        color: root.text
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 12
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.themes.length === 0
                    text: "No themes found"
                    color: root.text
                    font {
                        family: "Maple Mono NF"
                        pixelSize: 14
                    }
                }

                GridView {
                    id: grid

                    anchors {
                        top: header.bottom
                        topMargin: win.padding
                        left: parent.left
                        leftMargin: win.padding
                        right: parent.right
                        rightMargin: win.padding
                        bottom: parent.bottom
                        bottomMargin: win.padding
                    }
                    cellWidth: win.cellWidth
                    cellHeight: win.cellHeight
                    model: root.themes
                    clip: true
                    focus: true
                    keyNavigationWraps: false
                    highlightMoveDuration: 0
                    currentIndex: Math.max(0, root.themes.findIndex(t => t.name === root.current))

                    Component.onCompleted: forceActiveFocus()

                    Keys.onPressed: event => {
                        const moves = {
                            [Qt.Key_H]: moveCurrentIndexLeft,
                            [Qt.Key_Left]: moveCurrentIndexLeft,
                            [Qt.Key_L]: moveCurrentIndexRight,
                            [Qt.Key_Right]: moveCurrentIndexRight,
                            [Qt.Key_K]: moveCurrentIndexUp,
                            [Qt.Key_Up]: moveCurrentIndexUp,
                            [Qt.Key_J]: moveCurrentIndexDown,
                            [Qt.Key_Down]: moveCurrentIndexDown
                        };
                        if (event.key === Qt.Key_Escape) {
                            root.open = false;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (currentIndex >= 0 && currentIndex < root.themes.length)
                                root.pick(root.themes[currentIndex].name);
                        } else if (moves[event.key]) {
                            moves[event.key]();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    delegate: Item {
                        id: cell

                        required property var modelData
                        required property int index

                        readonly property bool selected: GridView.isCurrentItem
                        readonly property bool active: modelData.name === root.current

                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors {
                                fill: parent
                                margins: 6
                            }
                            radius: 12
                            color: cell.selected ? root.cardSelected : root.card
                            border {
                                width: cell.active ? 2 : 0
                                color: root.accent
                            }

                            ClippingRectangle {
                                id: thumbnail

                                anchors {
                                    top: parent.top
                                    left: parent.left
                                    right: parent.right
                                    margins: 10
                                }
                                height: width * 9 / 16
                                radius: 8
                                color: Colors.md3.surface_dim

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + cell.modelData.primary
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize: Qt.size(560, 315)
                                }
                            }

                            Text {
                                anchors {
                                    top: thumbnail.bottom
                                    topMargin: 8
                                    left: thumbnail.left
                                    right: thumbnail.right
                                }
                                text: cell.modelData.name + (cell.active ? "  (current)" : "")
                                elide: Text.ElideRight
                                color: cell.active ? root.accent : root.text
                                font {
                                    family: "Maple Mono NF"
                                    pixelSize: 14
                                    bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: grid.currentIndex = cell.index
                                onClicked: root.pick(cell.modelData.name)
                            }
                        }
                    }
                }
            }
        }
    }
}

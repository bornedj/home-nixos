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

    readonly property string home: Quickshell.env("HOME")

    function pick(name: string): void {
        applyProc.command = ["theme-switch", "apply", name];
        applyProc.running = true;
        open = false;
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            root.open = !root.open;
        }
    }

    // Theme names are dynamic, so the manifest is parsed by hand instead of
    // going through a JsonAdapter.
    FileView {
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
                root.themes = [];
            }
        }
        onLoadFailed: root.themes = []
    }

    FileView {
        path: root.home + "/.local/state/theme/current"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.current = text().trim()
        onLoadFailed: root.current = ""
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
            readonly property int columns: Math.max(1, Math.min(root.themes.length, 4, Math.floor((width * 0.85 - 2 * padding) / cellWidth)))
            readonly property int rows: Math.max(1, Math.ceil(root.themes.length / columns))

            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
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
                color: Colors.md3.surface
                radius: 12

                // Swallow clicks so they do not reach the dismiss area.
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
                        color: Colors.md3.primary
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
                        color: Colors.md3.on_surface_variant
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
                    color: Colors.md3.on_surface_variant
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
                            color: cell.selected ? Colors.md3.surface_container_highest : Colors.md3.surface_container
                            border {
                                width: cell.active ? 2 : 0
                                color: Colors.md3.primary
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
                                color: cell.active ? Colors.md3.primary : Colors.md3.on_surface
                                font {
                                    family: "Maple Mono NF"
                                    pixelSize: 14
                                    bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: grid.currentIndex = cell.index
                                onClicked: root.pick(cell.modelData.name)
                            }
                        }
                    }
                }
            }
        }
    }
}

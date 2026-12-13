pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Wayland

import "../"

Scope {
    id: root

    property list<DesktopEntry> apps: DesktopEntries.applications.values
    property string filter: ""
    readonly property var filteredApps: apps.filter(app => app && fuzzySearch(app.name, filter))
    property var targetScreen: null

    property bool open: false
    onOpenChanged: {
        if (!open) {
            filter = "";
        }
    }

    function fuzzySearch(name: string, substr: string): bool {
        if (substr.length === 0) {return true};
        let index = name.toLowerCase().indexOf(substr[0].toLowerCase());
        if (index === -1) {return false};
        return fuzzySearch(name.slice(index+1), substr.slice(1))
    }

    function themed(color: string, fallback: string): color {
        return color === "transparent" ? fallback : color;
    }
    readonly property color surface: themed(Colors.md3.surface, "#1e1e2e")
    readonly property color card: themed(Colors.md3.surface_container, "#313244")
    readonly property color cardSelected: themed(Colors.md3.surface_container_highest, "#45475a")
    readonly property color accent: themed(Colors.md3.primary, "#89b4fa")
    readonly property color text: themed(Colors.md3.on_surface, "#cdd6f4")
    readonly property color textMuted: themed(Colors.md3.on_surface_variant, "#a6adc8")

    function shellQuote(arg: string): string {
        return "'" + arg.replace(/'/g, "'\\''") + "'"
    }

    function pick(entry: DesktopEntry): void {
        const monitor = Hyprland.focusedMonitor;
        const workspace = Hyprland.focusedWorkspace;
        if (!monitor || !workspace || !entry.command.length) return;
        const args = entry.runInTerminal
            ? ["ghostty", "-e", ...entry.command]
            : entry.command

        const executable = args.map(shellQuote).join(" ");
        const command = entry.workingDirectory
            ? `cd ${shellQuote(entry.workingDirectory)} && exec ${executable}`
            : `exec ${executable}`

        Hyprland.dispatch(
            `hl.dsp.exec_cmd(${JSON.stringify(command)}, {
                monitor = ${JSON.stringify(monitor.name)},
                workspace = "${workspace.id}"
            })`
        )
        open = false
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            if (!root.open) {
                root.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null;
            }
            root.open = !root.open;
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: win

            readonly property real cellWidth: 240
            readonly property real cellHeight: 160
            readonly property real padding: 20
            readonly property real screenWidth: screen?.width ?? width
            readonly property int columns: 3
            readonly property int rows: Math.max(1, Math.min(3, Math.ceil(root.filteredApps.length / columns)))

            screen: root.targetScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "launcher"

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
                height: win.rows * win.cellHeight + header.height + 3 * win.padding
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
                    height: Math.max(title.implicitHeight, filterInput.height)

                    Text {
                        id: title

                        text: "Applications"
                        color: root.accent
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 16
                            bold: true
                        }
                    }

                    TextInput {
                        id: filterInput
                        anchors {
                            left: title.right
                            leftMargin: 16
                            verticalCenter: parent.verticalCenter
                        }
                        width: 240
                        height: 28

                        
                        color: root.text
                        selectionColor: root.accent
                        selectedTextColor: root.surface
                        cursorVisible: activeFocus

                        Component.onCompleted: forceActiveFocus()

                        font {
                            family: "Maple Mono NF"
                            pixelSize: 14
                        }
                        text: root.filter
                        onTextEdited: {
                            root.filter = text;
                            grid.currentIndex = 0;
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) {
                                grid.forceActiveFocus();
                                event.accepted = true;
                            } 
                        }
                        onAccepted: {
                            if (grid.currentIndex >= 0 &&
                                grid.currentIndex < root.filteredApps.length) {
                                root.pick(root.filteredApps[grid.currentIndex]);
                            }
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: filter.activeFocus ? "enter launch   esc navigate" : "hjkl move   i filter   ↵ launch   esc close"
                        color: root.text
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 12
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredApps.length === 0
                    text: "No app found"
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
                    model: root.filteredApps
                    clip: true
                    focus: true
                    keyNavigationWraps: false
                    highlightMoveDuration: 0
                    currentIndex: 0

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
                        } else if (event.key === Qt.Key_I) {
                            filterInput.forceActiveFocus()
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (currentIndex >= 0 && currentIndex < root.filteredApps.length)
                                root.pick(root.filteredApps[currentIndex]);
                        } else if (moves[event.key]) {
                            moves[event.key]();
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    delegate: Item {
                        id: cell

                        required property DesktopEntry modelData
                        required property int index

                        readonly property bool selected: GridView.isCurrentItem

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

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 20
                                spacing: 12

                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    width: 64
                                    height: 64

                                    source: Quickshell.iconPath(cell.modelData.icon)
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    sourceSize: Qt.size(64, 64)
                                }
                            }

                            Text {
                                width: parent.width
                                text: cell.modelData.name
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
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
                                onClicked: root.pick(cell.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}

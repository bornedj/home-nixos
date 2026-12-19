pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Wayland

import "../"
import "../containers"
import "../containers/FuzzySearch.js" as FuzzySearch

Scope {
    id: root

    property list<DesktopEntry> apps: DesktopEntries.applications.values
    readonly property var filteredApps: apps.filter(app => app && FuzzySearch.search(app.name, modal.filter))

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
        modal.opened = false
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            if (!modal.opened) {
                modal.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null;
            }
            modal.opened = !modal.opened;
        }
    }
    GridModal {
        id: modal
        title: "Applications"
        model: root.filteredApps
        searchable: true

        cellWidth: 240
        cellHeight: 160
        maxColumns: 3
        maxRows: 3

        emptyText: "No apps found"

        onSelected: entry => root.pick(entry)

        delegate: Item {
            id: cell
            required property DesktopEntry modelData
            required property int index

            readonly property bool selected: GridView.isCurrentItem

            width: GridView.view.cellWidth
            height: GridView.view.cellHeight

            Rectangle {
                anchors {
                    fill: parent
                    margins: 6
                }
                radius: 12
                color: cell.selected ? modal.cardSelected : modal.card
                border {
                    width: cell.selected ? 2 : 0
                    color: modal.accent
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
                    color: cell.selected ? modal.accent : modal.text

                    font {
                        family: "Maple Mono NF"
                        pixelSize: 14
                        bold: true
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: modal.currentIndex = cell.index
                    onClicked: root.pick(cell.modelData)
                }
            }
        }
    }
}

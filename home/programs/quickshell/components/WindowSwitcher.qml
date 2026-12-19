import "../"
import "../containers"
import "../containers/FuzzySearch.js" as FuzzySearch

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: root

    readonly property var filteredWindows: Hyprland.toplevels.values.filter(window =>
        // filter out the helper windows unassigned to monitors and workspaces
        // e.g. steam helper windows
        window.address
        && window.workspace !== null
        && window.monitor !== null
        && window.title.trim().length > 0
        && FuzzySearch.search(
            window.title + " " + (window.wayland?.appId ?? ""),
            modal.filter
        )
    )

    function pick(window: var) {
        if (!window?.address) return;
        modal.close()
        // normalize the address to be hexidecimal
        const address = `0x${window.address.replace(/^0x/, "")}`;
        console.log("focusing on window:", address)
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`)
    }

    IpcHandler {
        target: "window_switcher"

        function toggle(): void {
            if (!modal.opened) {
                modal.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null;
            }
            modal.opened = !modal.opened;
        }
    }

    GridModal {
        id: modal
        title: "Windows"
        model: root.filteredWindows
        searchable: true

        cellWidth: 300
        cellHeight: 214
        maxColumns: 4
        maxRows: 3
        emptyText: "No windows found"
        onSelected: window => root.pick(window)

        delegate: Item {
            id: cell

            required property var modelData
            required property int index

            readonly property bool selected: GridView.isCurrentItem

            width: GridView.view.cellWidth
            height: GridView.view.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 5

                radius: 10
                color: cell.selected ? modal.cardSelected : modal.card
                border.width: cell.selected ? 2 : 0
                border.color: modal.accent

                clip: true

                ScreencopyView {
                    id: preview

                    anchors {
                        fill: parent
                        margins: 8
                        bottomMargin: 36
                    }
                    captureSource: modal.opened
                        ? cell.modelData.wayland
                        : null

                    live: false
                }
                Text {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        margins: 12
                    }
                    text: cell.modelData.title
                    color: modal.text
                    elide: Text.ElideRight
                    font.pixelSize: 13
                }
            }
        }
    }
}

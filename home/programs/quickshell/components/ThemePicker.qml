pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../"
import "../containers"

Scope {
    id: root

    property var themes: []
    property string current: ""

    readonly property string home: Quickshell.env("HOME")

    function pick(name: string): void {
        applyProc.command = ["theme-switch", "apply", name];
        applyProc.running = true;
        modal.opened = false;
    }

    Process {
        id: applyProc
    }

    IpcHandler {
        target: "theme"

        function toggle(): void {
            if (!modal.opened) {
                modal.targetScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null;
                themesFile.reload();
                currentFile.reload();
            }
            modal.opened = !modal.opened;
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

    GridModal {
        id: modal

        title: "Themes"
        model: root.themes

        cellWidth: 300
        cellHeight: 214
        maxColumns: 4
        searchable: false
        initialIndex: Math.max(0, root.themes.findIndex(theme => theme.name === root.current))
        emptyText: "No themes found"
        onSelected: theme => root.pick(theme.name)

        delegate: Item {
            id: cell

            required property var modelData
            required property int index

            readonly property bool selected: GridView.isCurrentItem
            readonly property bool active: modelData.name === root.current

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
                    width: cell.active ? 2 : 0
                    color: modal.accent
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
                    color: cell.active ? modal.accent : modal.text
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
                    onClicked: root.pick(cell.modelData.name)
                }
            }
        }
    }
}

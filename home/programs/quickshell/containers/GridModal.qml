
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

import "../"

Scope {
    id: root

    property bool opened: false
    property var targetScreen: null

    property string title: ""
    property var model: []
    property Component delegate: null

    property real cellWidth: 240
    property real cellHeight: 160
    property int maxColumns: 4
    property int maxRows: 3

    property bool searchable: false
    property string filter: ""
    property int initialIndex: 0
    property string emptyText: "No results"

    signal selected(var item)
    signal dismissed()

    function close(): void {
        if (!opened) return;
        opened = false;
        dismissed();
    }

    onOpenedChanged: {
        if (!opened) filter = "";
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

    LazyLoader {
        active: root.opened

        PanelWindow {
            id: win

            readonly property real inset: 20
            readonly property int count: root.model?.length ?? 0
            readonly property int capacity: Math.max(1, Math.floor(
                (width * 0.85 - 2 * inset) / root.cellWidth
            ))

            // searchable keeps the full configured with even with one result
            // Non-searchable: sizes to number of items in the model
            readonly property int columns: root.searchable
                ? Math.max(1, Math.min(root.maxColumns, capacity))
                : Math.max(1, Math.min(count, root.maxColumns, capacity))

            readonly property int rows: Math.max(1,
                Math.min(root.maxRows, Math.ceil(count / columns)))

            readonly property real gridWidth: columns * root.cellWidth
            readonly property real gridHeight: rows * root.cellHeight

            screen: root.targetScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "grid-modal"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            function selectCurrent(): void {
                const i = grid.currentIndex;
                if (i >= 0 && i < count)
                    root.selected(root.model[i]);
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Colors.md3.scrim, 0.6)
                opacity: 0.8

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: panel
                anchors.centerIn: parent

                width: win.gridWidth + 2 * win.inset
                height: header.height + win.gridHeight + 3 * win.inset

                color: root.surface
                radius: 12

                MouseArea {
                    anchors.fill: parent
                }

                RowLayout {
                    id: header

                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: win.inset
                    }

                    height: 28
                    spacing: 12

                    Text {
                        id: heading
                        text: root.title
                        color: root.accent
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 16
                            bold: true
                        }
                        Layout.alignment: Qt.AlignVCenter
                    }

                    TextInput {
                        id: search

                        visible: root.searchable
                        Layout.fillWidth: true
                        Layout.minimumWidth: 80
                        Layout.alignment: Qt.AlignVCenter
                        color: root.text
                        selectionColor: root.accent

                        text: root.filter
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 14
                        }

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

                        onAccepted: win.selectCurrent()
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.maximumWidth: implicitWidth

                        text: search.activeFocus
                            ? "enter select   esc navigate"
                            : root.searchable
                                ? "hjkl move   i filter   enter select   esc close"
                                : "hjkl move   enter select   esc close"

                        color: root.textMuted
                        font {
                            family: "Maple Mono NF"
                            pixelSize: 12
                        }
                    }
                }

                Text {
                    anchors.centerIn: grid
                    visible: win.count === 0
                    text: root.emptyText
                    color: root.text
                }

                GridView {
                    id: grid

                    anchors {
                        top: header.bottom
                        topMargin: win.inset
                        left: parent.left
                        leftMargin: win.inset
                        right: parent.right
                        rightMargin: win.inset
                        bottom: parent.bottom
                        bottomMargin: win.inset
                    }

                    cellWidth: root.cellWidth
                    cellHeight: root.cellHeight
                    model: root.model
                    delegate: root.delegate

                    clip: true
                    focus: true
                    keyNavigationWraps: false
                    highlightMoveDuration: 0

                    Component.onCompleted: {
                        currentIndex = Math.max(0, Math.min(root.initialIndex, count - 1));
                        if (root.searchable)
                            search.forceActiveFocus();
                        else
                            forceActiveFocus();
                    }

                    Keys.onPressed: event => {
                        switch (event.key) {
                        case Qt.Key_H:
                        case Qt.Key_Left:
                            moveCurrentIndexLeft();
                            break;
                        case Qt.Key_L:
                        case Qt.Key_Right:
                            moveCurrentIndexRight();
                            break;
                        case Qt.Key_K:
                        case Qt.Key_Up:
                            moveCurrentIndexUp();
                            break;
                        case Qt.Key_J:
                        case Qt.Key_Down:
                            moveCurrentIndexDown();
                            break;
                        case Qt.Key_I:
                            if (!root.searchable) return;
                            search.forceActiveFocus();
                            break;
                        case Qt.Key_Return:
                        case Qt.Key_Enter:
                            win.selectCurrent();
                            break;
                        case Qt.Key_Escape:
                            root.close();
                            break;
                        default:
                            return;
                        }

                        event.accepted = true;
                    }
                }
            }
        }
    }
}


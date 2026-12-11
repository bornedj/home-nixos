import QtQuick
import QtQuick.Controls
import Quickshell.Widgets
import "../"

WrapperRectangle {
    id: root

    property bool isPowerMenuOpen: false

    color: Colors.base16.base01

    topLeftRadius: 12
    topRightRadius: 12
    bottomLeftRadius: isPowerMenuOpen ? 0 : 12
    bottomRightRadius: isPowerMenuOpen ? 0 : 12
    
    margin: 5

    Text {
        font.family: "Material Symbols Outlined"
        font.pixelSize: 20
        text: "settings_power"
        color: Colors.md3.tertiary

        MouseArea {
            anchors.fill: parent
            onClicked: root.isPowerMenuOpen = !root.isPowerMenuOpen
        }
    }
}

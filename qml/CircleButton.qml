import QtQuick

Rectangle {
    id: root
    property string glyph: "▶"
    property bool filled: false
    property int diameter: 42
    signal clicked()
    width: diameter
    height: diameter
    radius: diameter / 2
    color: filled ? "#F5FFFFFF" : (area.containsMouse ? "#30FFFFFF" : "#16FFFFFF")
    border.width: filled ? 0 : 1
    border.color: "#24FFFFFF"
    opacity: enabled ? 1 : 0.28

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.filled ? "#0B0715" : "white"
        font.pixelSize: Math.round(root.diameter * (root.glyph.length > 1 ? 0.27 : 0.39))
        font.weight: Font.Bold
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}

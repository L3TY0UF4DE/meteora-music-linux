import QtQuick

Rectangle {
    id: root
    property string glyph: "▶"
    property bool filled: false
    property bool active: false
    property string tooltip: ""
    property int diameter: 42
    signal clicked()
    width: diameter
    height: diameter
    radius: diameter / 2
    color: active ? "#4DA361FC" : (filled ? "#F5FFFFFF" : (area.containsMouse ? "#30FFFFFF" : "#16FFFFFF"))
    border.width: filled && !active ? 0 : 1
    border.color: active ? "#66CAA3FF" : "#24FFFFFF"
    opacity: enabled ? 1 : 0.28
    Accessible.name: root.tooltip

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.filled && !root.active ? "#0B0715" : "white"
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

import QtQuick
import "Theme.js" as Theme

Item {
    id: root
    implicitWidth: 470
    implicitHeight: 42
    property real totalDuration: app.player.duration || 0
    property real elapsed: app.position || 0
    property real fraction: totalDuration > 0 ? Math.min(1, Math.max(0, elapsed / totalDuration)) : 0
    signal seekRequested(real seconds)

    Rectangle {
        id: rail
        x: 0; y: 6
        width: parent.width
        height: 4
        radius: 2
        color: "#36FFFFFF"
    }
    Rectangle {
        x: 0; y: 6
        width: Math.max(0, rail.width * root.fraction)
        height: 4
        radius: 2
        color: Theme.accentBright
    }
    Rectangle {
        visible: root.totalDuration > 0
        width: 12; height: 12; radius: 6
        color: "white"
        x: Math.min(rail.width - 12, Math.max(0, rail.width * root.fraction - 6))
        y: 2
        border.color: "#66A361FC"; border.width: 1
    }
    MouseArea {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 22
        enabled: root.totalDuration > 0
        cursorShape: Qt.PointingHandCursor
        onPressed: (mouse) => root.seekRequested(Math.max(0, Math.min(root.totalDuration, mouse.x / width * root.totalDuration)))
        onPositionChanged: (mouse) => {
            if (pressed) root.seekRequested(Math.max(0, Math.min(root.totalDuration, mouse.x / width * root.totalDuration)))
        }
    }
    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        y: 25
        Text { text: Theme.fmt(root.elapsed); color: Theme.textSecondary; font.pixelSize: 11; font.weight: Font.Medium }
        Item { width: parent.width - 82; height: 1 }
        Text {
            color: Theme.textSecondary; font.pixelSize: 11; font.weight: Font.Medium
            text: "-" + Theme.fmt(Math.max(0, root.totalDuration - root.elapsed))
        }
    }
}

import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    Column {
        anchors.centerIn: parent
        width: Math.min(480, page.width - 80)
        spacing: 14
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 62; height: 62; radius: 18
            color: "#18FFFFFF"
            Text { anchors.centerIn: parent; text: "⇩"; color: Theme.textSecondary; font.pixelSize: 28; font.bold: true }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Downloads"
            color: "white"
            font.pixelSize: 22
            font.weight: Font.Bold
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Offline downloads are not part of this Linux test build yet."
            color: Theme.textSecondary
            font.pixelSize: 14
            lineHeight: 1.35
        }
    }
}

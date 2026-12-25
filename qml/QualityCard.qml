import QtQuick
import "Theme.js" as Theme

Rectangle {
    id: root
    property var stats: ({})
    property string headline: stats && stats.headline ? stats.headline : "Audio quality unavailable"
    property string detail: stats && stats.detail ? stats.detail : "No stream details from the server"

    implicitHeight: 62
    radius: 14
    color: "#16FFFFFF"
    border.color: "#26FFFFFF"
    border.width: 1
    clip: true

    Row {
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 13
        spacing: 11

        Rectangle {
            width: 38; height: 38
            radius: 10
            anchors.verticalCenter: parent.verticalCenter
            color: "#36A361FC"
            border.color: "#40CAA3FF"
            border.width: 1
            Text {
                anchors.centerIn: parent
                text: "♫"
                color: Theme.accentBright
                font.pixelSize: 20
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 49
            spacing: 2
            Text {
                text: "AUDIO QUALITY"
                color: Theme.textTertiary
                font.pixelSize: 9
                font.bold: true
                font.letterSpacing: 1.1
            }
            Text {
                text: root.headline
                color: "white"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                width: parent.width
                maximumLineCount: 1
            }
            Text {
                text: root.detail
                color: Theme.textSecondary
                font.pixelSize: 12
                elide: Text.ElideRight
                width: parent.width
                maximumLineCount: 1
            }
        }
    }
}

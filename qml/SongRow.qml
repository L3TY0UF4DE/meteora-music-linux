import QtQuick
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: root
    property var song: ({})
    property int number: 0
    property bool isCurrent: false
    property bool showQuality: false
    property bool hovered: false
    signal activated()
    signal queueRequested()
    implicitHeight: 56
    width: parent ? parent.width : 0

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        radius: 10
        color: root.isCurrent ? "#2BA361FC" : (root.hovered ? "#14FFFFFF" : "transparent")
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 11

        Text {
            visible: root.number > 0
            Layout.preferredWidth: 22
            horizontalAlignment: Text.AlignHCenter
            text: root.number
            color: root.isCurrent ? Theme.accentBright : Theme.textTertiary
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            radius: 8
            color: "#211A36"
            clip: true
            Text {
                anchors.centerIn: parent
                text: "♫"
                color: "#50FFFFFF"
                font.pixelSize: 16
            }
            Image {
                anchors.fill: parent
                source: root.song && root.song.artworkId ? app.imageUrl(root.song.artworkId, 160) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: root.song && root.song.name ? root.song.name : ""
                color: root.isCurrent ? Theme.accentBright : "white"
                font.pixelSize: 14
                font.weight: root.isCurrent ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                Layout.fillWidth: true
                text: {
                    if (root.showQuality && root.song && root.song.stats && root.song.stats.summary)
                        return root.song.stats.summary
                    if (root.song && root.song.artistAlbumLine)
                        return root.song.artistAlbumLine
                    if (root.song && root.song.subtitle)
                        return root.song.subtitle
                    return "Unknown artist"
                }
                color: Theme.textSecondary
                font.pixelSize: 12
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        Text {
            text: root.song && root.song.durationLabel ? root.song.durationLabel : "0:00"
            color: Theme.textTertiary
            font.pixelSize: 12
            Layout.preferredWidth: 38
            horizontalAlignment: Text.AlignRight
        }

        Rectangle {
            id: more
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            radius: 14
            color: moreArea.containsMouse ? "#24FFFFFF" : "transparent"
            Text {
                anchors.centerIn: parent
                text: "⋯"
                color: Theme.textSecondary
                font.pixelSize: 19
                font.bold: true
            }
            MouseArea {
                id: moreArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.queueRequested()
            }
        }
    }
}

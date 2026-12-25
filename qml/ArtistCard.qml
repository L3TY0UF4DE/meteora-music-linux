import QtQuick
import "Theme.js" as Theme

Item {
    id: root
    property var artist: ({})
    signal activated()
    implicitHeight: width + 38

    Rectangle {
        id: art
        width: parent.width
        height: width
        radius: 20
        color: "#231B39"
        clip: true
        Text {
            anchors.centerIn: parent
            text: "♫"
            color: "#50FFFFFF"
            font.pixelSize: Math.round(Math.max(22, width * 0.22))
        }
        Image {
            anchors.fill: parent
            source: root.artist && root.artist.artworkId ? app.imageUrl(root.artist.artworkId, Math.min(500, Math.round(root.width * 2.0))) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
    }
    Text {
        y: art.height + 7
        width: root.width
        height: 32
        text: root.artist && root.artist.name ? root.artist.name : ""
        color: "white"
        font.pixelSize: 12
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        maximumLineCount: 2
        lineHeight: 1.2
        clip: true
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}

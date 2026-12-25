import QtQuick
import "Theme.js" as Theme

Item {
    id: root
    property var album: ({})
    property bool hovered: false
    signal activated()
    signal queueRequested()
    implicitHeight: width + 67

    Rectangle {
        id: art
        width: parent.width
        height: width
        radius: 16
        color: "#211A36"
        clip: true

        Text {
            anchors.centerIn: parent
            text: "♫"
            color: "#50FFFFFF"
            font.pixelSize: Math.round(Math.max(28, width * 0.18))
        }
        Image {
            id: cover
            anchors.fill: parent
            source: root.album && root.album.artworkId ? app.imageUrl(root.album.artworkId, Math.min(700, Math.round(root.width * 2.2))) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }
        Rectangle {
            visible: root.album && root.album.productionYear
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 9
            height: 23
            width: yearText.implicitWidth + 16
            radius: 11
            color: "#B3000000"
            Text {
                id: yearText
                anchors.centerIn: parent
                text: root.album && root.album.productionYear ? root.album.productionYear : ""
                color: "#F2FFFFFF"
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
    }

    Text {
        id: title
        y: art.height + 9
        width: root.width
        height: 38
        text: root.album && root.album.name ? root.album.name : ""
        color: "white"
        font.pixelSize: 14
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        maximumLineCount: 2
        lineHeight: 1.22
        clip: true
        verticalAlignment: Text.AlignTop
    }
    Text {
        y: title.y + title.height + 1
        width: root.width
        height: 18
        text: root.album && root.album.artistLine ? root.album.artistLine : "Unknown artist"
        color: Theme.textSecondary
        font.pixelSize: 12
        font.weight: Font.Medium
        elide: Text.ElideRight
        maximumLineCount: 1
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.activated()
    }

    Rectangle {
        id: moreButton
        width: 30; height: 30; radius: 15
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 8
        anchors.rightMargin: 8
        color: moreMouse.containsMouse ? "#B3000000" : "#80000000"
        Text {
            anchors.centerIn: parent
            text: "⋯"
            color: "#F2FFFFFF"
            font.pixelSize: 20
            font.bold: true
        }
        MouseArea {
            id: moreMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.queueRequested()
        }
    }
}

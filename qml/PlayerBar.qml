import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Rectangle {
    id: root
    height: 70
    color: "#F0100B1D"
    clip: true

    property var track: app.player.current
    property bool hasTrack: !!track

    Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: Theme.hairline }
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        height: 2
        width: root.width * (app.player.duration > 0 ? Math.min(1, app.position / app.player.duration) : 0)
        color: Theme.accentBright
    }

    visible: hasTrack

    MouseArea {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * 0.45
        cursorShape: Qt.PointingHandCursor
        onClicked: app.openNowPlaying()
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Rectangle {
            width: 44; height: 44; radius: 9
            color: "#211A36"; clip: true
            Text { anchors.centerIn: parent; text: "♫"; color: "#50FFFFFF"; font.pixelSize: 18 }
            Image {
                anchors.fill: parent
                source: root.track && root.track.artworkId ? app.imageUrl(root.track.artworkId, 160) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
            }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(300, root.width * 0.28)
            spacing: 2
            Text { text: root.track ? root.track.name : ""; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
            Text { text: root.track ? (root.track.artistLine || "Unknown artist") : ""; color: Theme.textSecondary; font.pixelSize: 12; elide: Text.ElideRight; width: parent.width }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 12
        CircleButton { diameter: 32; glyph: "◀◀"; enabled: app.player.index > 0; onClicked: app.previousTrack() }
        CircleButton { diameter: 42; filled: true; glyph: app.player.isPlaying ? "Ⅱ" : "▶"; onClicked: app.togglePlayPause() }
        CircleButton { diameter: 32; glyph: "▶▶"; enabled: app.player.index + 1 < app.player.queueLength; onClicked: app.nextTrack() }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: openText.implicitWidth + 28
        height: 32
        radius: 16
        color: openArea.containsMouse ? "#2AFFFFFF" : "#16FFFFFF"
        border.color: "#24FFFFFF"; border.width: 1
        Text { id: openText; anchors.centerIn: parent; text: "Now Playing"; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold }
        MouseArea { id: openArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.openNowPlaying() }
    }
}

import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Rectangle {
    id: root
    height: 70
    color: "#F0100B1D"
    clip: true

    property var track: app.player.current
    property bool hasTrack: !!track

    Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: Theme.hairline }

    Item {
        id: leftBlock
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(260, root.width * 0.3)
        height: 44

        Rectangle {
            width: 42; height: 42; radius: 9
            color: "#211A36"
            Text { anchors.centerIn: parent; text: "♫"; color: "#50FFFFFF"; font.pixelSize: 18 }
            RoundedImage {
                anchors.fill: parent
                radius: 9
                source: root.track && root.track.artworkId ? app.imageUrl(root.track.artworkId, 160) : ""
            }
        }
        Column {
            x: 52
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 54
            spacing: 2
            Text {
                text: root.hasTrack ? root.track.name : "Nothing Playing"
                color: root.hasTrack ? "white" : "#BFFFFFFF"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                width: parent.width
            }
            Text {
                text: root.hasTrack ? (root.track.artistLine || "Unknown artist") : "Pick a song to start listening"
                color: Theme.textSecondary
                font.pixelSize: 12
                elide: Text.ElideRight
                width: parent.width
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: root.hasTrack
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: app.openNowPlaying()
        }
    }

    Column {
        id: centerBlock
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(350, root.width * 0.4)
        spacing: 0

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            CircleButton { diameter: 26; glyph: "◀◀"; enabled: root.hasTrack && app.player.index > 0; onClicked: app.previousTrack() }
            CircleButton { diameter: 34; filled: true; glyph: app.player.isPlaying ? "Ⅱ" : "▶"; enabled: root.hasTrack; onClicked: app.togglePlayPause() }
            CircleButton { diameter: 26; glyph: "▶▶"; enabled: root.hasTrack && app.player.index + 1 < app.player.queueLength; onClicked: app.nextTrack() }
        }

        Item {
            id: miniScrubber
            width: parent.width
            height: 24
            property real total: app.player.duration || 0
            property real elapsed: app.position || 0
            property real fraction: total > 0 ? Math.min(1, Math.max(0, elapsed / total)) : 0

            Text {
                x: 0; y: 3
                width: 30
                text: Theme.fmt(miniScrubber.elapsed)
                color: Theme.textTertiary; font.pixelSize: 10; font.weight: Font.Medium
            }
            Text {
                anchors.right: parent.right; y: 3
                width: 30
                horizontalAlignment: Text.AlignRight
                text: Theme.fmt(miniScrubber.total)
                color: Theme.textTertiary; font.pixelSize: 10; font.weight: Font.Medium
            }
            Rectangle {
                id: miniRail
                x: 36; y: 9
                width: miniScrubber.width - 72
                height: 3; radius: 1.5
                color: "#33FFFFFF"
            }
            Rectangle {
                x: miniRail.x; y: miniRail.y
                width: miniRail.width * miniScrubber.fraction
                height: 3; radius: 1.5
                color: Theme.accentBright
            }
            Rectangle {
                visible: miniScrubber.total > 0
                width: 8; height: 8; radius: 4
                color: "white"
                x: miniRail.x + Math.max(0, miniRail.width * miniScrubber.fraction - 4)
                y: miniRail.y - 2.5
            }
            MouseArea {
                x: miniRail.x; width: miniRail.width; height: 18; y: 1
                enabled: miniScrubber.total > 0
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => app.seek(Math.max(0, Math.min(miniScrubber.total, mouse.x / width * miniScrubber.total)))
                onPositionChanged: (mouse) => {
                    if (pressed) app.seek(Math.max(0, Math.min(miniScrubber.total, mouse.x / width * miniScrubber.total)))
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        CircleButton {
            diameter: 32
            glyph: "❝"
            enabled: root.hasTrack
            tooltip: "Lyrics"
            onClicked: {
                if (!app.player.nowPlaying) app.openNowPlaying()
                app.togglePanel("lyrics")
            }
        }
        CircleButton {
            diameter: 32
            glyph: "⤢"
            enabled: root.hasTrack
            tooltip: "Now Playing"
            onClicked: app.openNowPlaying()
        }
    }
}

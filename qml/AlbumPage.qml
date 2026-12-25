import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    QueueActionPopup { id: queuePopup }

    property var album: app.state.album || ({})
    property int coverSize: Math.min(260, Math.max(190, page.width * 0.27))
    property bool canPlay: !app.state.albumTracksLoading && app.state.albumTracksCount > 0

    function totalDuration() {
        var total = 0
        var tracks = app.albumTracks || []
        for (var i = 0; i < tracks.length; ++i) total += (tracks[i].duration || 0)
        return total
    }

    ScrollView {
        id: scroll
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 4
        clip: true
        contentWidth: page.width
        contentHeight: Math.max(page.height, albumColumn.height + 40)

        Item {
            width: page.width
            height: albumColumn.height + 40
            Column {
                id: albumColumn
                x: 28
                width: page.width - 56
                spacing: 22

                Row {
                    id: hero
                    width: albumColumn.width
                    spacing: 26
                    Rectangle {
                        width: page.coverSize
                        height: page.coverSize
                        radius: 18
                        clip: true
                        color: "#211A36"
                        Text { anchors.centerIn: parent; text: "♫"; color: "#50FFFFFF"; font.pixelSize: 50 }
                        RoundedImage {
                            anchors.fill: parent
                            radius: 18
                            source: page.album && page.album.artworkId ? app.imageUrl(page.album.artworkId, 600) : ""
                        }
                    }
                    Column {
                        width: hero.width - page.coverSize - 26
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Text { text: "ALBUM"; color: Theme.accentBright; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.7 }
                        Text {
                            text: page.album && page.album.name ? page.album.name : ""
                            color: "white"; font.pixelSize: 29; font.weight: Font.Bold
                            width: parent.width
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            lineHeight: 1.1
                        }
                        Text {
                            text: page.album && page.album.artistLine ? page.album.artistLine : "Unknown artist"
                            color: Theme.accentBright; font.pixelSize: 17; font.weight: Font.DemiBold
                            width: parent.width
                            elide: Text.ElideRight
                        }
                        Text {
                            text: {
                                var bits = []
                                if (page.album && page.album.productionYear) bits.push(page.album.productionYear)
                                if (app.state.albumTracksLoading) bits.push("Loading tracks…")
                                else {
                                    bits.push(app.state.albumTracksCount + (app.state.albumTracksCount === 1 ? " track" : " tracks"))
                                    if (page.totalDuration() > 0) bits.push(Theme.fmt(page.totalDuration()))
                                }
                                return bits.join(" · ")
                            }
                            color: Theme.textSecondary; font.pixelSize: 13; font.weight: Font.Medium
                        }
                        Row {
                            spacing: 10
                            Rectangle {
                                width: 118; height: 42; radius: 21
                                color: page.canPlay ? Theme.accent : "#33A361FC"
                                opacity: page.canPlay ? 1 : 0.55
                                Text { anchors.centerIn: parent; text: "▶  Play"; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold }
                                MouseArea { anchors.fill: parent; enabled: page.canPlay; cursorShape: Qt.PointingHandCursor; onClicked: app.playAlbum(false) }
                            }
                            Rectangle {
                                width: 118; height: 42; radius: 21
                                color: shuffleArea.containsMouse ? "#2BFFFFFF" : "#16FFFFFF"
                                border.color: "#24FFFFFF"; border.width: 1
                                opacity: page.canPlay ? 1 : 0.55
                                Text { anchors.centerIn: parent; text: "⤨  Shuffle"; color: "white"; font.pixelSize: 14; font.weight: Font.DemiBold }
                                MouseArea { id: shuffleArea; anchors.fill: parent; enabled: page.canPlay; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.playAlbum(true) }
                            }
                            Rectangle {
                                width: 40; height: 42; radius: 21
                                color: moreArea.containsMouse ? "#2BFFFFFF" : "#16FFFFFF"
                                border.color: "#24FFFFFF"; border.width: 1
                                Text { anchors.centerIn: parent; text: "⋯"; color: "white"; font.pixelSize: 21; font.bold: true }
                                MouseArea { id: moreArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: queuePopup.openFor("album", page.album.id, page.album.name) }
                            }
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 28
                    Text { text: "Tracks"; color: "white"; font.pixelSize: 21; font.weight: Font.Bold }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 76; anchors.verticalCenter: parent.verticalCenter
                        text: app.state.albumTracksCount
                        color: Theme.textTertiary; font.pixelSize: 13; font.weight: Font.Medium
                    }
                }

                Text {
                    visible: app.state.albumTracksLoading
                    text: "Loading tracks…"
                    color: Theme.textSecondary
                    font.pixelSize: 13
                }
                Text {
                    visible: !!app.state.albumTracksError
                    text: app.state.albumTracksError
                    color: "#FFD0B0"
                    font.pixelSize: 13
                }
                Rectangle {
                    visible: !!app.state.albumTracksError
                    width: 112; height: 34; radius: 17
                    color: "#2CA361FC"
                    Text { anchors.centerIn: parent; text: "Try Again"; color: "white"; font.pixelSize: 13 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.openAlbum(page.album.id) }
                }

                Column {
                    visible: !app.state.albumTracksLoading && !app.state.albumTracksError && app.state.albumTracksCount > 0
                    width: parent.width
                    spacing: 0
                    Item {
                        width: parent.width
                        height: 26
                        Text { x: 94; anchors.verticalCenter: parent.verticalCenter; text: "TITLE"; color: Theme.textTertiary; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.1 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 49; anchors.verticalCenter: parent.verticalCenter; text: "TIME"; color: Theme.textTertiary; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 1.1 }
                        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Theme.hairline }
                    }
                    Repeater {
                        model: app.albumTracks
                        delegate: SongRow {
                            width: albumColumn.width
                            height: 56
                            song: modelData
                            number: index + 1
                            showQuality: true
                            isCurrent: !!(app.player.current && app.player.current.id === modelData.id)
                            onActivated: app.playFromList("album", index)
                            onQueueRequested: queuePopup.openFor("song", modelData.id, modelData.name)
                        }
                    }
                }
            }
        }
    }
}

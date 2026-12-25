import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    QueueActionPopup { id: queuePopup }

    property var artist: app.state.artist || ({})

    Rectangle {
        id: backButton
        x: 24; y: 20
        width: backText.implicitWidth + 24
        height: 34
        radius: 17
        color: backArea.containsMouse ? "#24FFFFFF" : "#12FFFFFF"
        border.color: "#1EFFFFFF"; border.width: 1
        Text { id: backText; anchors.centerIn: parent; text: "‹  Back"; color: Theme.textSecondary; font.pixelSize: 14; font.weight: Font.Medium }
        MouseArea { id: backArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.back() }
    }

    ScrollView {
        id: scroll
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: backButton.bottom; anchors.bottom: parent.bottom
        anchors.topMargin: 10
        clip: true
        contentWidth: page.width
        contentHeight: Math.max(page.height - 72, artistColumn.height + 40)

        Item {
            width: page.width
            height: artistColumn.height + 40

            Column {
                id: artistColumn
                x: 28
                width: page.width - 56
                spacing: 20

                Text { text: "ARTIST"; color: Theme.accentBright; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.7 }
                Text {
                    text: page.artist.name || ""
                    color: "white"
                    font.pixelSize: 34
                    font.weight: Font.Bold
                    width: parent.width
                    wrapMode: Text.Wrap
                }
                Text {
                    text: app.state.artistAlbumsCount + (app.state.artistAlbumsCount === 1 ? " album" : " albums")
                          + " · " + app.state.artistSongsCount + (app.state.artistSongsCount === 1 ? " song" : " songs")
                    color: Theme.textSecondary
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Text { visible: app.state.artistAlbumsCount > 0; text: "Albums"; color: "white"; font.pixelSize: 21; font.weight: Font.Bold }
                Flow {
                    visible: app.state.artistAlbumsCount > 0
                    width: parent.width
                    spacing: 16
                    Repeater {
                        model: app.artistAlbums
                        delegate: AlbumCard {
                            width: 168
                            album: modelData
                            onActivated: app.openAlbum(modelData.id)
                            onQueueRequested: queuePopup.openFor("album", modelData.id, modelData.name)
                        }
                    }
                }

                Text {
                    visible: app.state.artistSongsCount > 0 || app.state.songsLoading
                    text: app.state.songsLoading && app.state.artistSongsCount === 0 ? "Loading songs…" : "Songs"
                    color: "white"
                    font.pixelSize: 21
                    font.weight: Font.Bold
                }
                Column {
                    width: parent.width
                    spacing: 0
                    Repeater {
                        model: app.artistSongs
                        delegate: SongRow {
                            width: artistColumn.width
                            height: 56
                            song: modelData
                            isCurrent: !!(app.player.current && app.player.current.id === modelData.id)
                            onActivated: app.playFromList("artist", index)
                            onQueueRequested: queuePopup.openFor("song", modelData.id, modelData.name)
                        }
                    }
                }
            }
        }
    }
}

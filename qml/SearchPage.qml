import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    QueueActionPopup { id: queuePopup }

    property bool hasResults: app.state.searchArtistsCount > 0 || app.state.searchAlbumsCount > 0 || app.state.searchSongsCount > 0
    property bool showEmpty: app.state.searchTerm.length > 0 && !app.state.searchBusy && !app.state.searchError && !hasResults

    Text {
        x: 30; y: 12
        visible: app.state.searchBusy
        text: "Searching Jellyfin…"
        color: Theme.textTertiary
        font.pixelSize: 12
    }
    Text {
        x: 30; y: 12
        visible: !!app.state.searchError
        text: app.state.searchError
        color: "#FFD0B0"
        font.pixelSize: 13
    }

    PageMessage {
        visible: page.showEmpty
        message: "No artists, albums or songs match “" + app.state.searchTerm + "”."
    }

    ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        visible: !page.showEmpty
        contentWidth: page.width
        contentHeight: Math.max(page.height, results.height + 48)

        Item {
            width: page.width
            height: results.height + 48

            Column {
                id: results
                x: 28
                y: 12
                width: page.width - 56
                spacing: 18

                Text {
                    visible: app.state.searchTerm.length === 0
                    text: "Search your Jellyfin library from the field above."
                    color: Theme.textSecondary
                    font.pixelSize: 17
                    font.weight: Font.Medium
                }

                Column {
                    visible: app.state.searchArtistsCount > 0
                    width: parent.width
                    height: visible ? implicitHeight : 0
                    spacing: 10
                    Text { text: "Artists"; color: "white"; font.pixelSize: 19; font.weight: Font.Bold }
                    Flow {
                        width: parent.width
                        spacing: 14
                        Repeater {
                            model: app.searchArtists
                            delegate: ArtistCard {
                                width: 122
                                artist: modelData
                                onActivated: app.openArtist(modelData.id)
                            }
                        }
                    }
                }

                Column {
                    visible: app.state.searchAlbumsCount > 0
                    width: parent.width
                    height: visible ? implicitHeight : 0
                    spacing: 10
                    Text { text: "Albums"; color: "white"; font.pixelSize: 19; font.weight: Font.Bold }
                    Flow {
                        width: parent.width
                        spacing: 16
                        Repeater {
                            model: app.searchAlbums
                            delegate: AlbumCard {
                                width: 166
                                album: modelData
                                onActivated: app.openAlbum(modelData.id)
                                onQueueRequested: queuePopup.openFor("album", modelData.id, modelData.name)
                            }
                        }
                    }
                }

                Column {
                    visible: app.state.searchSongsCount > 0
                    width: parent.width
                    height: visible ? implicitHeight : 0
                    spacing: 4
                    Text { text: "Songs"; color: "white"; font.pixelSize: 19; font.weight: Font.Bold }
                    Repeater {
                        model: app.searchSongs
                        delegate: SongRow {
                            width: results.width
                            song: modelData
                            isCurrent: !!(app.player.current && app.player.current.id === modelData.id)
                            onActivated: app.playFromList("search", index)
                            onQueueRequested: queuePopup.openFor("song", modelData.id, modelData.name)
                        }
                    }
                }
            }
        }
    }
}

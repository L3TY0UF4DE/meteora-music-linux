import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    property bool waiting: app.state.loading && app.state.artistsCount === 0
    property bool failed: !!app.state.loadingError && !app.state.loading

    Item {
        id: header
        x: 28; y: 24
        width: page.width - 56
        height: 76
        Text { text: "Artists"; color: "white"; font.pixelSize: 30; font.weight: Font.Bold }
        Text {
            y: 40
            text: app.state.artistsCount + (app.state.artistsCount === 1 ? " artist" : " artists")
            color: Theme.textSecondary; font.pixelSize: 14; font.weight: Font.Medium
        }
    }

    GridView {
        id: grid
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: header.bottom; anchors.bottom: parent.bottom
        anchors.leftMargin: 20; anchors.rightMargin: 20
        anchors.topMargin: 6; anchors.bottomMargin: 8
        clip: true
        visible: app.state.artistsCount > 0
        cacheBuffer: 500
        property int columns: Math.max(3, Math.min(8, Math.floor(width / 160)))
        cellWidth: width / columns
        cellHeight: cellWidth + 40
        model: app.artists
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Item {
            width: grid.cellWidth
            height: grid.cellHeight
            ArtistCard {
                width: parent.width - 16
                anchors.horizontalCenter: parent.horizontalCenter
                artist: modelData
                onActivated: app.openArtist(modelData.id)
            }
        }
    }

    PageMessage {
        visible: page.waiting || page.failed || (app.state.artistsCount === 0 && !app.state.loading)
        busy: page.waiting
        failed: page.failed
        message: page.failed ? app.state.loadingError : page.waiting ? "Loading your artists…" : "No artists yet"
        onRetryRequested: app.retry()
    }
}

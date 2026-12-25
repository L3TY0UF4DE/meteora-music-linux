import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    QueueActionPopup { id: queuePopup }

    property bool waiting: app.state.loading && app.state.albumsCount === 0
    property bool failed: !!app.state.loadingError && !app.state.loading

    Item {
        id: header
        x: 28; y: 24
        width: page.width - 56
        height: 76
        Text {
            text: "Albums"
            color: "white"
            font.pixelSize: 30
            font.weight: Font.Bold
        }
        Text {
            y: 40
            text: app.state.albumsCount + (app.state.albumsCount === 1 ? " album in your collection" : " albums in your collection")
            color: Theme.textSecondary
            font.pixelSize: 14
            font.weight: Font.Medium
        }
    }

    GridView {
        id: grid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 6
        anchors.bottomMargin: 8
        clip: true
        visible: app.state.albumsCount > 0
        cacheBuffer: 600
        property int columns: Math.max(2, Math.min(6, Math.floor(width / 200)))
        cellWidth: width / columns
        cellHeight: cellWidth + 72
        model: app.albums
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: Item {
            width: grid.cellWidth
            height: grid.cellHeight
            AlbumCard {
                width: parent.width - 18
                anchors.horizontalCenter: parent.horizontalCenter
                album: modelData
                onActivated: app.openAlbum(modelData.id)
                onQueueRequested: queuePopup.openFor("album", modelData.id, modelData.name)
            }
        }
    }

    PageMessage {
        visible: page.waiting || page.failed || (app.state.albumsCount === 0 && !app.state.loading)
        busy: page.waiting
        failed: page.failed
        message: page.failed ? app.state.loadingError
                              : page.waiting ? "Loading your album collection…"
                              : "No albums yet"
        onRetryRequested: app.retry()
    }
}

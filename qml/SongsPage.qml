import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    QueueActionPopup { id: queuePopup }

    property bool waiting: app.state.songsLoading && app.state.songsCount === 0
    property bool failed: !!app.state.songsError && app.state.songsCount === 0

    Item {
        id: header
        x: 28; y: 24
        width: page.width - 56
        height: 76
        Text { text: "Songs"; color: "white"; font.pixelSize: 30; font.weight: Font.Bold }
        Text {
            y: 40
            text: {
                if (app.state.songsLoaded) return app.state.songsCount + " songs · sorted by title"
                if (app.state.songsCount > 0) return app.state.songsCount + " of " + app.state.songsTotal + " songs loaded…"
                return "Loading your songs…"
            }
            color: Theme.textSecondary; font.pixelSize: 14; font.weight: Font.Medium
        }
    }

    ListView {
        id: songList
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: header.bottom; anchors.bottom: parent.bottom
        anchors.leftMargin: 14; anchors.rightMargin: 14
        anchors.topMargin: 4; anchors.bottomMargin: 4
        clip: true
        visible: app.state.songsCount > 0
        cacheBuffer: 900
        spacing: 0
        model: app.songs
        section.property: "sortLetter"
        section.criteria: ViewSection.FullString
        section.delegate: Item {
            width: songList.width
            height: 32
            Text {
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                text: section
                color: Theme.accentBright
                font.pixelSize: 12
                font.weight: Font.Bold
                font.letterSpacing: 1.1
            }
            Rectangle { x: 36; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; height: 1; color: Theme.hairline }
        }
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        delegate: SongRow {
            width: songList.width
            song: modelData
            number: index + 1
            isCurrent: !!(app.player.current && app.player.current.id === modelData.id)
            onActivated: app.playFromList("songs", index)
            onQueueRequested: queuePopup.openFor("song", modelData.id, modelData.name)
        }

        footer: Item {
            width: songList.width
            height: app.state.songsLoading && app.state.songsCount > 0 ? 52 : 0
            visible: height > 0
            BusyIndicator { anchors.centerIn: parent; width: 24; height: 24; running: parent.visible }
            Text { anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "Loading more songs…"; color: Theme.textTertiary; font.pixelSize: 11 }
        }
    }

    PageMessage {
        visible: page.waiting || page.failed || (app.state.songsLoaded && app.state.songsCount === 0)
        busy: page.waiting
        failed: page.failed
        message: page.failed ? app.state.songsError : page.waiting ? "Loading your songs…" : "No songs yet"
        onRetryRequested: app.retrySongs()
    }
}

import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Item {
    id: root
    anchors.fill: parent
    property var lines: (app.player.lyrics && app.player.lyrics.lines) ? app.player.lyrics.lines : []
    property bool synced: !!(app.player.lyrics && app.player.lyrics.synced)
    property string state: app.player.lyricsState || "idle"

    ListView {
        id: lyricList
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 12
        clip: true
        spacing: 0
        model: root.lines
        visible: root.state === "loaded" && root.lines.length > 0

        delegate: Item {
            width: lyricList.width
            height: lineText.implicitHeight + 18
            property bool active: root.synced && index === app.lyricIndex
            Text {
                id: lineText
                x: 8
                y: 7
                width: parent.width - 16
                text: modelData.text
                color: parent.active ? "white" : "#70FFFFFF"
                font.pixelSize: 23
                font.weight: parent.active ? Font.Bold : Font.DemiBold
                wrapMode: Text.Wrap
                lineHeight: 1.22
                elide: Text.ElideRight
                maximumLineCount: 4
            }
        }
    }

    Text {
        anchors.centerIn: parent
        width: Math.min(430, root.width - 50)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: Theme.textSecondary
        font.pixelSize: 15
        visible: root.state === "notfound" || root.state === "failed" || ((root.state === "loading" || root.state === "idle") && root.lines.length === 0)
        text: {
            if (root.state === "notfound") return "No lyrics for this track."
            if (root.state === "failed") return "Couldn't load lyrics. Toggle Lyrics to try again."
            if (root.lines.length === 0) return "Loading lyrics…"
            return ""
        }
    }

    Connections {
        target: app
        function onLyricIndexChanged() {
            if (lyricList.visible && app.lyricIndex >= 0)
                lyricList.positionViewAtIndex(app.lyricIndex, ListView.Center)
        }
        function onPlayerChanged() {
            if (lyricList.visible && app.lyricIndex >= 0)
                Qt.callLater(function() { lyricList.positionViewAtIndex(app.lyricIndex, ListView.Center) })
        }
    }
    onLinesChanged: if (lyricList.visible && app.lyricIndex >= 0) Qt.callLater(function() { lyricList.positionViewAtIndex(app.lyricIndex, ListView.Center) })
}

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

    ScrollView {
        id: scroll
        anchors.fill: parent
        visible: !page.waiting && !page.failed
        clip: true
        contentWidth: page.width
        contentHeight: Math.max(page.height, homeColumn.height + 96)

        Item {
            width: page.width
            height: homeColumn.height + 96

            Column {
                id: homeColumn
                x: 28
                y: 24
                width: page.width - 56
                spacing: 20

                Text {
                    text: "Home"
                    color: "white"
                    font.pixelSize: 30
                    font.weight: Font.Bold
                }

                Rectangle {
                    width: homeColumn.width
                    height: 148
                    radius: 24
                    clip: true
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#432665" }
                        GradientStop { position: 1.0; color: "#18122E" }
                    }
                    border.color: "#22FFFFFF"
                    border.width: 1

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: -70
                        anchors.topMargin: -80
                        width: 310; height: 310; radius: 155
                        color: "#14CAA3FF"
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 28
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        Text {
                            text: Theme.greeting() + ", " + (app.state.userName || "")
                            color: "white"
                            font.pixelSize: 28
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "Here's what's new in your library."
                            color: "#C9FFFFFF"
                            font.pixelSize: 15
                            font.weight: Font.Medium
                        }
                        Row {
                            spacing: 8
                            Rectangle {
                                width: serverPill.implicitWidth + 26
                                height: 28; radius: 14
                                color: "#24FFFFFF"
                                border.color: "#26FFFFFF"; border.width: 1
                                Text {
                                    id: serverPill
                                    anchors.centerIn: parent
                                    text: "▣  " + (app.state.serverName || "Jellyfin")
                                    color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold
                                }
                            }
                            Rectangle {
                                height: 28; radius: 14
                                width: countPill.implicitWidth + 24
                                color: "#1AFFFFFF"
                                Text {
                                    id: countPill
                                    anchors.centerIn: parent
                                    text: app.state.recentAlbumsCount + " new albums"
                                    color: "#C9FFFFFF"; font.pixelSize: 12; font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }

                Item {
                    width: homeColumn.width
                    height: 28
                    Text {
                        text: "Recently Added"
                        color: "white"
                        font.pixelSize: 23
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: app.state.recentAlbumsCount + " albums"
                        color: Theme.textTertiary
                        font.pixelSize: 12
                    }
                }

                ListView {
                    id: recentList
                    width: homeColumn.width
                    height: 242
                    orientation: ListView.Horizontal
                    spacing: 16
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: app.recentAlbums
                    delegate: Item {
                        width: 170
                        height: 242
                        AlbumCard {
                            width: 170
                            album: modelData
                            onActivated: app.openAlbum(modelData.id)
                            onQueueRequested: queuePopup.openFor("album", modelData.id, modelData.name)
                        }
                    }
                }

                Text {
                    text: "Browse Your Library"
                    color: "white"
                    font.pixelSize: 23
                    font.weight: Font.Bold
                }

                Flow {
                    width: homeColumn.width
                    spacing: 14

                    Repeater {
                        model: [
                            { "label": "Albums", "info": "The full collection", "key": "albums", "glyph": "▤" },
                            { "label": "Artists", "info": "Every artist", "key": "artists", "glyph": "♙" },
                            { "label": "Songs", "info": "All tracks", "key": "songs", "glyph": "♫" },
                            { "label": "Search", "info": "Find anything", "key": "search", "glyph": "⌕" }
                        ]
                        delegate: Rectangle {
                            width: (homeColumn.width - 14) / 2
                            height: 72
                            radius: 16
                            color: tileMouse.containsMouse ? "#19FFFFFF" : "#10FFFFFF"
                            border.color: "#17FFFFFF"
                            border.width: 1
                            property string countText: {
                                if (modelData.key === "albums") return app.state.albumsCount + " albums"
                                if (modelData.key === "artists") return app.state.artistsCount + " artists"
                                if (modelData.key === "songs") return Math.max(app.state.songsTotal, app.state.songsCount) + " songs"
                                return "Artists, albums, songs"
                            }
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 13
                                Rectangle {
                                    width: 42; height: 42; radius: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: "#2CA361FC"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.glyph
                                        color: Theme.accentBright
                                        font.pixelSize: 21
                                    }
                                }
                                Column {
                                    width: parent.width - 55
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Text { text: modelData.label; color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold }
                                    Text { text: countText; color: Theme.textSecondary; font.pixelSize: 12 }
                                }
                            }
                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: app.go(modelData.key)
                            }
                        }
                    }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 14
        visible: page.waiting || page.failed
        BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: page.waiting; visible: page.waiting }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: page.failed ? app.state.loadingError : "Loading your music…"
            color: page.failed ? "#FFD0B0" : Theme.textSecondary
            font.pixelSize: 15
        }
        Rectangle {
            visible: page.failed
            anchors.horizontalCenter: parent.horizontalCenter
            width: 100; height: 36; radius: 18
            color: "#2CA361FC"
            Text { anchors.centerIn: parent; text: "Try Again"; color: "white"; font.weight: Font.DemiBold }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: app.retry() }
        }
    }
}

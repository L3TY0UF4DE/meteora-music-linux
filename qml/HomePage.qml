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
        contentHeight: Math.max(page.height, homeColumn.height + 48)

        Item {
            width: page.width
            height: homeColumn.height + 48

            Column {
                id: homeColumn
                x: 28
                y: 12
                width: page.width - 56
                spacing: 20

                Rectangle {
                    width: homeColumn.width
                    height: 152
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

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 42
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9
                        opacity: 0.8
                        Repeater {
                            model: [0.24, 0.36, 0.22, 0.48, 0.70, 0.92, 0.66, 0.42, 0.56, 0.80, 0.62, 0.38, 0.28, 0.18]
                            delegate: Rectangle {
                                width: 11
                                height: 132 * modelData
                                radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                color: index % 3 === 1 ? "#26CAA3FF" : "#1DFFFFFF"
                            }
                        }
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
                                    text: "▤  " + (app.state.serverName || "Jellyfin")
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

                GridView {
                    id: recentGrid
                    width: homeColumn.width
                    height: cellHeight * Math.ceil(app.state.recentAlbumsCount / Math.max(1, columns))
                    visible: app.state.recentAlbumsCount > 0
                    clip: true
                    interactive: false
                    cacheBuffer: 400

                    property int columns: Math.max(2, Math.min(5, Math.floor((width + 16) / 172)))
                    cellWidth: width / columns
                    cellHeight: cellWidth + 72
                    model: app.recentAlbums

                    delegate: Item {
                        width: recentGrid.cellWidth
                        height: recentGrid.cellHeight
                        AlbumCard {
                            width: parent.width - 16
                            anchors.horizontalCenter: parent.horizontalCenter
                            album: modelData
                            onActivated: app.openAlbum(modelData.id)
                            onQueueRequested: queuePopup.openFor("album", modelData.id, modelData.name)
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

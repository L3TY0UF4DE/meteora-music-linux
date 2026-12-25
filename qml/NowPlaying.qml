import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: root
    anchors.fill: parent

    property var track: app.player.current
    property string panel: app.player.panel || ""
    property bool fullScreen: false
    property real heroArt: Math.max(200, Math.min(360, Math.min(root.height - 430, root.width * 0.36)))
    property real leftWidth: Math.min(420, Math.max(300, root.width * 0.34))
    property real leftArt: Math.min(root.leftWidth, Math.max(180, root.height - 450))

    signal toggleFullscreen()

    function metaLine(item) {
        if (!item) return ""
        var parts = []
        if (item.artistLine) parts.push(item.artistLine)
        if (item.album) parts.push(item.album)
        return parts.length ? parts.join(" • ") : "Unknown artist"
    }

    Backdrop { anchors.fill: parent }

    Image {
        anchors.fill: parent
        visible: !!root.track
        source: root.track ? app.imageUrl(root.track.artworkId, 500) : ""
        fillMode: Image.PreserveAspectCrop
        opacity: 0.28
        asynchronous: true
        cache: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#4D000000" }
            GradientStop { position: 0.45; color: "#7D000000" }
            GradientStop { position: 1.0; color: "#E6000000" }
        }
    }

    Item {
        id: topBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 54
        z: 10

        CircleButton {
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            diameter: 36
            glyph: "✕"
            onClicked: app.closeNowPlaying()
        }

        Text {
            anchors.centerIn: parent
            text: "NOW PLAYING"
            color: "#80FFFFFF"
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 1.6
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            width: fullText.implicitWidth + 28
            height: 32
            radius: 16
            color: fullArea.containsMouse ? "#30FFFFFF" : "#16FFFFFF"
            border.color: "#24FFFFFF"; border.width: 1
            Text {
                id: fullText
                anchors.centerIn: parent
                text: root.fullScreen ? "Exit Full Screen" : "Full Screen"
                color: "white"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: fullArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleFullscreen()
            }
        }
    }

    Item {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: topBar.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 30
        anchors.rightMargin: 30
        anchors.bottomMargin: 70

        // ---- centered hero -------------------------------------------------
        Column {
            id: hero
            visible: root.panel === "" && !!root.track
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 4
            width: Math.min(620, parent.width)
            spacing: 10

            Rectangle {
                width: root.heroArt
                height: width
                anchors.horizontalCenter: parent.horizontalCenter
                radius: 20
                clip: true
                color: "#211A36"
                Text { anchors.centerIn: parent; text: "♫"; color: "#50FFFFFF"; font.pixelSize: Math.round(Math.max(36, width * 0.18)) }
                Image {
                    anchors.fill: parent
                    source: root.track ? app.imageUrl(root.track.artworkId, 900) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }
                Rectangle {
                    anchors.fill: parent; radius: parent.radius; color: "transparent"
                    border.color: "#2AFFFFFF"; border.width: 1
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.track ? root.track.name : ""
                color: "white"
                font.pixelSize: 27
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 1.1
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.metaLine(root.track)
                color: Theme.textSecondary
                font.pixelSize: 14
                font.weight: Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            QualityCard {
                width: Math.min(390, parent.width)
                anchors.horizontalCenter: parent.horizontalCenter
                stats: root.track ? root.track.stats : ({})
            }
            Text {
                visible: !!(app.player.error && app.player.error.length > 0)
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: app.player.error
                color: "#FFD0B0"
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            PlaybackScrubber {
                width: Math.min(470, parent.width)
                anchors.horizontalCenter: parent.horizontalCenter
                onSeekRequested: (seconds) => app.seek(seconds)
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16
                topPadding: 2

                CircleButton {
                    diameter: 38
                    glyph: "◀◀"
                    enabled: app.player.index > 0
                    onClicked: app.previousTrack()
                }
                CircleButton {
                    diameter: 54
                    glyph: app.player.isPlaying ? "Ⅱ" : "▶"
                    filled: true
                    onClicked: app.togglePlayPause()
                }
                CircleButton {
                    diameter: 38
                    glyph: "▶▶"
                    enabled: app.player.index + 1 < app.player.queueLength
                    onClicked: app.nextTrack()
                }
            }
        }

        // ---- lyrics / up next split ---------------------------------------
        Item {
            id: split
            visible: root.panel !== "" && !!root.track
            anchors.fill: parent
            anchors.topMargin: 12

            Row {
                id: splitRow
                anchors.fill: parent
                spacing: 28

                Column {
                    id: leftColumn
                    width: root.leftWidth
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9

                    Rectangle {
                        width: root.leftArt
                        height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        radius: 18
                        clip: true
                        color: "#211A36"
                        Text { anchors.centerIn: parent; text: "♫"; color: "#50FFFFFF"; font.pixelSize: 36 }
                        Image {
                            anchors.fill: parent
                            source: root.track ? app.imageUrl(root.track.artworkId, 700) : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }
                    }
                    Text {
                        width: parent.width
                        text: root.track ? root.track.name : ""
                        color: "white"; font.pixelSize: 23; font.weight: Font.Bold
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: root.metaLine(root.track)
                        color: Theme.textSecondary; font.pixelSize: 13; font.weight: Font.Medium
                        elide: Text.ElideRight; maximumLineCount: 1
                    }
                    QualityCard {
                        width: parent.width
                        stats: root.track ? root.track.stats : ({})
                    }
                    PlaybackScrubber {
                        width: parent.width
                        onSeekRequested: (seconds) => app.seek(seconds)
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 14
                        CircleButton { diameter: 36; glyph: "◀◀"; enabled: app.player.index > 0; onClicked: app.previousTrack() }
                        CircleButton { diameter: 50; glyph: app.player.isPlaying ? "Ⅱ" : "▶"; filled: true; onClicked: app.togglePlayPause() }
                        CircleButton { diameter: 36; glyph: "▶▶"; enabled: app.player.index + 1 < app.player.queueLength; onClicked: app.nextTrack() }
                    }
                }

                Item {
                    id: rightArea
                    width: splitRow.width - root.leftWidth - 28
                    height: splitRow.height

                    LyricsView {
                        visible: root.panel === "lyrics"
                        anchors.fill: parent
                        anchors.leftMargin: 10
                    }

                    Rectangle {
                        id: queueBox
                        visible: root.panel === "queue"
                        anchors.fill: parent
                        radius: 22
                        color: "#12FFFFFF"
                        border.color: "#1CFFFFFF"
                        border.width: 1
                        clip: true

                        Item {
                            id: queueHeader
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 60
                            Text {
                                x: 20; anchors.verticalCenter: parent.verticalCenter
                                text: "Up Next"
                                color: "white"; font.pixelSize: 20; font.weight: Font.Bold
                            }
                            Text {
                                anchors.right: parent.right; anchors.rightMargin: 20
                                anchors.verticalCenter: parent.verticalCenter
                                text: app.upNext.length + " tracks"
                                color: Theme.textTertiary; font.pixelSize: 12; font.weight: Font.Medium
                            }
                            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Theme.hairline }
                        }

                        ListView {
                            id: queueList
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: queueHeader.bottom
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.bottomMargin: 8
                            clip: true
                            model: app.upNext
                            spacing: 2
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            delegate: Item {
                                width: queueList.width
                                height: 50
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 9
                                    color: queueMouse.containsMouse ? "#18FFFFFF" : "transparent"
                                }
                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Text {
                                        width: 22
                                        anchors.verticalCenter: parent.verticalCenter
                                        horizontalAlignment: Text.AlignRight
                                        text: modelData.queueIndex + 1
                                        color: Theme.textTertiary
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }
                                    Rectangle {
                                        width: 36; height: 36
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 7
                                        color: "#211A36"
                                        clip: true
                                        Image {
                                            anchors.fill: parent
                                            source: app.imageUrl(modelData.artworkId, 140)
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                        }
                                    }
                                    Column {
                                        width: parent.width - 78 - 46
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 1
                                        Text {
                                            width: parent.width
                                            text: modelData.name
                                            color: "white"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                        }
                                        Text {
                                            width: parent.width
                                            text: modelData.artistAlbumLine || modelData.subtitle || "Unknown artist"
                                            color: Theme.textSecondary
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                        }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.durationLabel
                                        color: Theme.textTertiary
                                        font.pixelSize: 11
                                    }
                                }
                                MouseArea {
                                    id: queueMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: app.jumpToQueueIndex(modelData.queueIndex)
                                }
                            }

                            Item {
                                anchors.centerIn: parent
                                width: parent.width - 60
                                height: 60
                                visible: app.upNext.length === 0
                                Text {
                                    anchors.centerIn: parent
                                    width: parent.width
                                    text: "Nothing Up Next"
                                    color: Theme.textSecondary
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- bottom-right panel toggles --------------------------------------
    Row {
        id: panelSwitcher
        visible: !!root.track
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 26
        anchors.bottomMargin: 22
        spacing: 8
        z: 20

        Rectangle {
            width: lyricsLabel.implicitWidth + 26
            height: 34; radius: 17
            color: root.panel === "lyrics" ? "#4DA361FC" : (lyricsArea.containsMouse ? "#30FFFFFF" : "#16FFFFFF")
            border.color: root.panel === "lyrics" ? "#66CAA3FF" : "#24FFFFFF"
            border.width: 1
            Text {
                id: lyricsLabel
                anchors.centerIn: parent
                text: "Lyrics"
                color: "white"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: lyricsArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: app.togglePanel("lyrics")
            }
        }
        Rectangle {
            width: queueLabel.implicitWidth + 26
            height: 34; radius: 17
            color: root.panel === "queue" ? "#4DA361FC" : (queueArea.containsMouse ? "#30FFFFFF" : "#16FFFFFF")
            border.color: root.panel === "queue" ? "#66CAA3FF" : "#24FFFFFF"
            border.width: 1
            Text {
                id: queueLabel
                anchors.centerIn: parent
                text: "Up Next"
                color: "white"
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: queueArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: app.togglePanel("queue")
            }
        }
    }

    Text {
        visible: !root.track
        anchors.centerIn: parent
        text: "Nothing Playing"
        color: Theme.textSecondary
        font.pixelSize: 20
        font.weight: Font.DemiBold
    }
}

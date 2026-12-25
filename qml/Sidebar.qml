import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Rectangle {
    id: root

    gradient: Gradient {
        GradientStop { position: 0.0; color: "#E8181230" }
        GradientStop { position: 1.0; color: "#F0100B1D" }
    }

    Rectangle { anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom; width: 1; color: Theme.hairline }

    function currentLibraryName() {
        var ls = app.state.libraries || []
        for (var i = 0; i < ls.length; i++) {
            if (ls[i].id === app.state.libraryId) return ls[i].name
        }
        return "Music"
    }

    function isActive(key) {
        if (app.state.page === key) return true
        if (app.state.page === "album" && key === "albums") return true
        if (app.state.page === "artist" && key === "artists") return true
        return false
    }

    Column {
        id: topColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: 18
        spacing: 8

        Item {
            width: topColumn.width
            height: 46

            RoundedImage {
                x: 0
                y: 1
                width: 40; height: 40
                radius: 10
                asynchronous: false
                source: "../assets/app-icon.png"
            }
            Column {
                x: 52
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: "Meteora"
                    color: "white"
                    font.pixelSize: 17
                    font.weight: Font.Bold
                }
                Text {
                    text: "MUSIC FOR LINUX"
                    color: Theme.textTertiary
                    font.pixelSize: 8
                    font.weight: Font.Bold
                    font.letterSpacing: 1.25
                }
            }
        }

        Item {
            width: topColumn.width
            height: 22
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Library"
                color: Theme.textSecondary
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            Rectangle {
                id: libraryButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 24
                width: libraryLabel.implicitWidth + 20
                radius: 8
                color: libArea.containsMouse ? "#18FFFFFF" : "transparent"
                Text {
                    id: libraryLabel
                    anchors.centerIn: parent
                    text: root.currentLibraryName() + "  ▾"
                    color: Theme.textTertiary
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: libArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: libraryPopup.open()
                }
            }
        }

        Repeater {
            model: [
                { "label": "Home", "key": "home", "glyph": "⌂" },
                { "label": "Albums", "key": "albums", "glyph": "▦" },
                { "label": "Artists", "key": "artists", "glyph": "◎" },
                { "label": "Songs", "key": "songs", "glyph": "♫" }
            ]
            delegate: Rectangle {
                width: topColumn.width
                height: 40
                radius: 11
                property bool active: root.isActive(modelData.key)
                color: active ? "#34A361FC" : (navArea.containsMouse ? "#14FFFFFF" : "transparent")
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    spacing: 12
                    Text {
                        width: 20
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.glyph
                        color: active ? Theme.accentBright : Theme.textSecondary
                        font.pixelSize: 18
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: active ? "white" : "#D9FFFFFF"
                        font.pixelSize: 14
                        font.weight: active ? Font.DemiBold : Font.Medium
                    }
                }
                MouseArea {
                    id: navArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: app.go(modelData.key)
                }
            }
        }

        Item { width: 1; height: 7 }
        Text {
            anchors.leftMargin: 12
            text: "Offline"
            color: Theme.textTertiary
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Rectangle {
            width: topColumn.width
            height: 40
            radius: 11
            property bool active: app.state.page === "downloads"
            color: active ? "#34A361FC" : (downloadArea.containsMouse ? "#14FFFFFF" : "transparent")
            Row {
                anchors.fill: parent
                anchors.leftMargin: 12
                spacing: 12
                Text {
                    width: 20
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: "⇩"
                    color: active ? Theme.accentBright : Theme.textSecondary
                    font.pixelSize: 17
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Downloads"
                    color: active ? "white" : "#D9FFFFFF"
                    font.pixelSize: 14
                    font.weight: active ? Font.DemiBold : Font.Medium
                }
            }
            MouseArea {
                id: downloadArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: app.go("downloads")
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 14
        spacing: 8
        Rectangle { width: parent.width; height: 1; color: Theme.hairline }
        Row {
            width: parent.width
            spacing: 10
            Rectangle {
                width: 32; height: 32; radius: 16
                color: Theme.accent
                Text { anchors.centerIn: parent; text: (app.state.userName || "?").substring(0,1).toUpperCase(); color: "white"; font.pixelSize: 12; font.bold: true }
            }
            Column {
                width: parent.width - 42
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text { text: app.state.userName || ""; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
                Row {
                    spacing: 5
                    Rectangle { width: 5; height: 5; radius: 3; color: "#5CE08A"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: app.state.serverName || ""; color: Theme.textSecondary; font.pixelSize: 10; elide: Text.ElideRight; width: parent.width - 10 }
                }
            }
        }
        Rectangle {
            width: parent.width; height: 28; radius: 8
            color: signoutMouse.containsMouse ? "#18FFFFFF" : "transparent"
            Text { anchors.centerIn: parent; text: "Sign out"; color: Theme.textTertiary; font.pixelSize: 11; font.weight: Font.Medium }
            MouseArea { id: signoutMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.logout() }
        }
    }

    Popup {
        id: libraryPopup
        width: 210
        padding: 10
        modal: false
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            color: Theme.surfaceStrong
            radius: 14
            border.color: "#42B69CFF"
            border.width: 1
        }
        contentItem: Column {
            spacing: 2
            Text {
                width: parent.width
                text: "LIBRARIES"
                color: Theme.accentBright
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1.2
                bottomPadding: 6
            }
            Repeater {
                model: app.state.libraries
                delegate: Rectangle {
                    width: 186
                    height: 34
                    radius: 8
                    color: libItemMouse.containsMouse ? "#22FFFFFF" : "transparent"
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.name + (modelData.id === app.state.libraryId ? "  ✓" : "")
                        color: modelData.id === app.state.libraryId ? Theme.accentBright : "white"
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: libItemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            app.selectLibrary(modelData.id)
                            libraryPopup.close()
                        }
                    }
                }
            }
        }
    }
}

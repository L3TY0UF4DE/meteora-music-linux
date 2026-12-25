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

    Column {
        id: topColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: 14
        spacing: 12

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/meteora-logo.png"
            width: 78
            height: 97
            fillMode: Image.PreserveAspectFit
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "MUSIC FOR LINUX"
            color: Theme.textTertiary
            font.pixelSize: 8
            font.weight: Font.Bold
            font.letterSpacing: 1.5
        }

        ComboBox {
            id: libraryCombo
            width: parent.width
            height: 36
            textRole: "name"
            model: app.state.libraries
            currentIndex: {
                var ls = app.state.libraries || []
                for (var i = 0; i < ls.length; i++) {
                    if (ls[i].id === app.state.libraryId) return i
                }
                return -1
            }
            onActivated: (index) => app.selectLibrary(libraryCombo.model[index].id)
            contentItem: Text {
                leftPadding: 12
                rightPadding: 24
                verticalAlignment: Text.AlignVCenter
                text: libraryCombo.currentText || "Music"
                color: "white"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            indicator: Text { x: libraryCombo.width - 20; y: (libraryCombo.height - height) / 2; text: "▾"; color: Theme.textSecondary; font.pixelSize: 13 }
            background: Rectangle { radius: 11; color: "#18FFFFFF"; border.color: "#24FFFFFF"; border.width: 1 }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.hairline }

        Repeater {
            model: [
                { "label": "Home", "key": "home", "glyph": "⌂" },
                { "label": "Albums", "key": "albums", "glyph": "▦" },
                { "label": "Artists", "key": "artists", "glyph": "◎" },
                { "label": "Songs", "key": "songs", "glyph": "♫" },
                { "label": "Search", "key": "search", "glyph": "⌕" }
            ]
            delegate: Rectangle {
                width: topColumn.width
                height: 42
                radius: 12
                color: active ? "#34A361FC" : (navArea.containsMouse ? "#14FFFFFF" : "transparent")
                property bool active: app.state.page === modelData.key ||
                    (app.state.page === "album" && modelData.key === "albums") ||
                    (app.state.page === "artist" && modelData.key === "artists")
                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 13
                    spacing: 12
                    Text {
                        width: 20
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.glyph
                        color: active ? Theme.accentBright : Theme.textSecondary
                        font.pixelSize: 19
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
                width: 30; height: 30; radius: 15
                color: Theme.accent
                Text { anchors.centerIn: parent; text: (app.state.userName || "?").substring(0,1).toUpperCase(); color: "white"; font.pixelSize: 12; font.bold: true }
            }
            Column {
                width: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text { text: app.state.userName || ""; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
                Text { text: app.state.serverName || ""; color: Theme.textSecondary; font.pixelSize: 10; elide: Text.ElideRight; width: parent.width }
            }
        }
        Rectangle {
            width: parent.width; height: 30; radius: 9
            color: signoutMouse.containsMouse ? "#18FFFFFF" : "transparent"
            Text { anchors.centerIn: parent; text: "Sign out"; color: Theme.textTertiary; font.pixelSize: 12; font.weight: Font.Medium }
            MouseArea { id: signoutMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.logout() }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: root
    height: 56

    property string page: app.state.page || "home"
    property bool isDetail: page === "album" || page === "artist"
    property bool isAlbum: page === "album"

    function titleFor(pageName) {
        if (pageName === "home") return "Home"
        if (pageName === "albums") return "Albums"
        if (pageName === "artists") return "Artists"
        if (pageName === "songs") return "Songs"
        if (pageName === "search") return "Search"
        if (pageName === "downloads") return "Downloads"
        return ""
    }

    Row {
        x: 26
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        CircleButton {
            visible: root.isDetail
            diameter: 34
            glyph: "‹"
            onClicked: app.back()
        }
        CircleButton {
            visible: root.isAlbum
            diameter: 34
            glyph: "+"
            enabled: !!(app.state.album && app.state.album.id)
            onClicked: app.queueAlbum(app.state.album.id, "queue")
        }
        Text {
            visible: !root.isDetail
            text: root.titleFor(root.page)
            color: "white"
            font.pixelSize: 16
            font.weight: Font.DemiBold
            font.letterSpacing: 0.2
        }
    }

    TextField {
        id: searchField
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(380, Math.max(220, root.width * 0.34))
        height: 36
        color: "white"
        placeholderText: "Search artists, albums, songs"
        placeholderTextColor: Theme.textTertiary
        selectionColor: "#AAA361FC"
        selectedTextColor: "white"
        font.pixelSize: 14
        selectByMouse: true
        leftPadding: 36
        rightPadding: 28
        background: Rectangle {
            radius: 18
            color: "#16FFFFFF"
            border.width: 1
            border.color: searchField.activeFocus ? "#80CAA3FF" : "#20FFFFFF"
        }
        onTextEdited: {
            if (app.state.page !== "search") app.go("search")
            searchTimer.restart()
        }
        onAccepted: {
            searchTimer.stop()
            if (app.state.page !== "search") app.go("search")
            app.search(text)
        }

        Text {
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            text: "⌕"
            color: Theme.textTertiary
            font.pixelSize: 18
        }

        Rectangle {
            visible: searchField.text.length > 0
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: 11
            color: clearMouse.containsMouse ? "#33FFFFFF" : "#18FFFFFF"
            Text { anchors.centerIn: parent; text: "×"; color: "#D9FFFFFF"; font.pixelSize: 16; font.bold: true }
            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    searchTimer.stop()
                    searchField.text = ""
                    app.search("")
                }
            }
        }
    }

    Timer {
        id: searchTimer
        interval: 380
        repeat: false
        onTriggered: app.search(searchField.text)
    }

    Component.onCompleted: searchField.text = app.state.searchTerm || ""

    Connections {
        target: app
        function onStateChanged() {
            if (!app.state.loggedIn) searchField.text = ""
        }
    }

    // Round "what's playing" shortcut, placed between the title area and the
    // search field just like the macOS toolbar.
    Rectangle {
        id: nowButton
        anchors.right: searchField.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: nowMouse.containsMouse ? "#2BA361FC" : "#16A361FC"
        border.width: 1
        border.color: app.player.current ? "#66CAA3FF" : "#30FFFFFF"
        Text {
            anchors.centerIn: parent
            text: app.player.isPlaying ? "Ⅱ" : "▶"
            color: app.player.current ? Theme.accentBright : Theme.textTertiary
            font.pixelSize: app.player.isPlaying ? 15 : 15
            font.weight: Font.Bold
        }
        MouseArea {
            id: nowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (app.player.current) app.openNowPlaying()
                else app.showToast("Pick a song to start listening")
            }
        }
    }
}

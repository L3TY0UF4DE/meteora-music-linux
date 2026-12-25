import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import "Theme.js" as Theme

ApplicationWindow {
    id: window
    width: 1120
    height: 700
    minimumWidth: 900
    minimumHeight: 600
    visible: true
    title: "Meteora Music"
    color: "#08070D"

    property bool launching: true
    property bool fullNowPlaying: window.visibility === Window.FullScreen

    function sourceForPage(page) {
        if (page === "home") return "HomePage.qml"
        if (page === "albums") return "AlbumsPage.qml"
        if (page === "artists") return "ArtistsPage.qml"
        if (page === "songs") return "SongsPage.qml"
        if (page === "search") return "SearchPage.qml"
        if (page === "album") return "AlbumPage.qml"
        if (page === "artist") return "ArtistPage.qml"
        if (page === "downloads") return "DownloadsPage.qml"
        return "HomePage.qml"
    }

    Backdrop { anchors.fill: parent }

    Item {
        id: shell
        anchors.fill: parent
        visible: app.state.loggedIn && !app.player.nowPlaying

        Sidebar {
            id: sidebar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 224
        }

        TopBar {
            id: topBar
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
        }

        Loader {
            id: pageLoader
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: topBar.bottom
            anchors.bottom: playerBar.top
            active: app.state.loggedIn
            source: app.state.loggedIn ? window.sourceForPage(app.state.page) : ""
        }

        PlayerBar {
            id: playerBar
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 70
        }
    }

    LoginPage {
        anchors.fill: parent
        visible: !app.state.loggedIn
    }

    NowPlaying {
        anchors.fill: parent
        visible: app.state.loggedIn && app.player.nowPlaying
        fullScreen: window.fullNowPlaying
        onToggleFullscreen: {
            window.visibility = window.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen
        }
        z: 20
    }

    Rectangle {
        id: toast
        z: 200
        visible: app.toast.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16
        height: 42
        width: toastText.implicitWidth + 56
        radius: 21
        color: "#F2221A38"
        border.color: "#2EFFFFFF"
        border.width: 1
        Text {
            id: toastText
            anchors.centerIn: parent
            text: app.toast.length > 0 ? "✓  " + app.toast : ""
            color: "white"
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    LaunchSplash {
        anchors.fill: parent
        visible: window.launching
        z: 100
        onFinished: window.launching = false
    }
}

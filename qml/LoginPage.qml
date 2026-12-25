import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Item {
    id: page
    anchors.fill: parent

    Backdrop { anchors.fill: parent }

    function doLogin() {
        if (app.state.loginBusy) return
        app.login(serverField.text, userField.text, passField.text)
    }

    Column {
        anchors.centerIn: parent
        width: 420
        spacing: 14

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/meteora-logo.png"
            width: 108
            height: 134
            fillMode: Image.PreserveAspectFit
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Meteora Music"
            color: "white"
            font.pixelSize: 30
            font.weight: Font.Bold
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "A lightweight Jellyfin player for Linux"
            color: Theme.textSecondary
            font.pixelSize: 14
        }

        Rectangle {
            width: parent.width
            height: form.height + 48
            radius: 22
            color: "#18FFFFFF"
            border.color: "#26FFFFFF"
            border.width: 1

            Column {
                id: form
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                spacing: 11

                Text { text: "SIGN IN TO YOUR SERVER"; color: Theme.accentBright; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.4 }
                TextField {
                    id: serverField
                    width: parent.width
                    height: 44
                    placeholderText: "https://your-jellyfin-server"
                    color: "white"; placeholderTextColor: Theme.textTertiary
                    font.pixelSize: 14
                    selectByMouse: true
                    leftPadding: 14
                    background: Rectangle { radius: 12; color: "#18FFFFFF"; border.color: "#24FFFFFF"; border.width: 1 }
                }
                TextField {
                    id: userField
                    width: parent.width
                    height: 44
                    placeholderText: "Username"
                    color: "white"; placeholderTextColor: Theme.textTertiary
                    font.pixelSize: 14
                    selectByMouse: true
                    leftPadding: 14
                    background: Rectangle { radius: 12; color: "#18FFFFFF"; border.color: "#24FFFFFF"; border.width: 1 }
                    Keys.onReturnPressed: passField.forceActiveFocus()
                }
                TextField {
                    id: passField
                    width: parent.width
                    height: 44
                    placeholderText: "Password"
                    echoMode: TextInput.Password
                    color: "white"; placeholderTextColor: Theme.textTertiary
                    font.pixelSize: 14
                    selectByMouse: true
                    leftPadding: 14
                    background: Rectangle { radius: 12; color: "#18FFFFFF"; border.color: "#24FFFFFF"; border.width: 1 }
                    Keys.onReturnPressed: page.doLogin()
                }

                Rectangle {
                    width: parent.width
                    height: 46
                    radius: 16
                    color: app.state.loginBusy ? "#55A361FC" : Theme.accent
                    border.color: "#40CAA3FF"; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: app.state.loginBusy ? "Signing in…" : "Sign In"
                        color: "white"
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    MouseArea { anchors.fill: parent; enabled: !app.state.loginBusy; cursorShape: Qt.PointingHandCursor; onClicked: page.doLogin() }
                }
                Text {
                    width: parent.width
                    visible: !!app.state.loginError
                    text: app.state.loginError
                    color: "#FFD0B0"
                    font.pixelSize: 12
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    Component.onCompleted: serverField.forceActiveFocus()
}

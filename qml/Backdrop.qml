import QtQuick
import "Theme.js" as Theme

Item {
    id: root
    Image {
        anchors.fill: parent
        source: "../assets/app-background.png"
        fillMode: Image.Stretch
        asynchronous: false
    }
}

import QtQuick
import QtMultimedia
import "Theme.js" as Theme

Item {
    id: root
    anchors.fill: parent
    z: 100
    property real reveal: 0
    signal finished()

    Backdrop { anchors.fill: parent }

    Image {
        anchors.centerIn: parent
        width: 560; height: 560
        source: "../assets/glow.png"
        fillMode: Image.PreserveAspectFit
        opacity: root.reveal * 0.95
        scale: 0.90 + 0.12 * root.reveal
    }

    Item {
        anchors.centerIn: parent
        width: 290; height: 290
        opacity: root.reveal * 0.9
        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.color: "#20FFFFFF"; border.width: 1 }
        Rectangle { x: (parent.width - width) / 2; y: -3; width: 8; height: 8; radius: 4; color: Theme.accentBright }
        RotationAnimator on rotation { from: 0; to: 360; duration: 5000; loops: Animation.Infinite; running: true }
    }

    Column {
        anchors.centerIn: parent
        spacing: 18
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../assets/meteora-logo.png"
            width: 153; height: 190
            fillMode: Image.PreserveAspectFit
            opacity: root.reveal
            scale: 0.86 + 0.14 * root.reveal
            transformOrigin: Item.Center
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "METEORA MUSIC"
            color: "#8FFFFFFF"
            opacity: root.reveal
            font.pixelSize: 12
            font.weight: Font.DemiBold
            font.letterSpacing: 3.2
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        text: "Your Jellyfin library, beautifully yours."
        color: "#6BFFFFFF"
        opacity: root.reveal
        font.pixelSize: 13
        font.weight: Font.Medium
    }

    SoundEffect {
        id: chime
        source: "../assets/meteora-startup.wav"
        volume: 0.84
    }
    Timer { interval: 180; running: true; onTriggered: chime.play() }
    Timer { interval: 1620; running: true; onTriggered: fade.start() }
    NumberAnimation {
        id: fade
        target: root
        property: "opacity"
        to: 0
        duration: 300
        easing.type: Easing.InOutQuad
        onFinished: root.finished()
    }
    NumberAnimation {
        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: 900
        easing.type: Easing.OutCubic
        running: true
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
}

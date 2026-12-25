import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "Theme.js" as Theme

Popup {
    id: root
    property string kind: "song"
    property string targetId: ""
    property string subject: ""
    width: 310
    padding: 14
    modal: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    function openFor(kind, id, title) {
        root.kind = kind
        root.targetId = id
        root.subject = title || ""
        root.open()
    }

    function choose(placement) {
        if (root.kind === "album") app.queueAlbum(root.targetId, placement)
        else app.queueSong(root.targetId, placement)
        root.close()
    }

    background: Rectangle {
        color: Theme.surfaceStrong
        radius: 15
        border.color: "#42B69CFF"
        border.width: 1
    }

    contentItem: ColumnLayout {
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: "QUEUE ACTIONS"
            color: Theme.accentBright
            font.pixelSize: 10
            font.bold: true
            font.letterSpacing: 1.3
            Layout.bottomMargin: 2
        }
        Text {
            Layout.fillWidth: true
            text: root.subject
            color: "white"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            maximumLineCount: 2
            Layout.bottomMargin: 9
        }

        Repeater {
            model: [
                { "label": "Play Next", "placement": "next" },
                { "label": "Play After Current Album", "placement": "after_album" },
                { "label": "Add to Queue", "placement": "queue" }
            ]
            delegate: Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 9
                color: area.containsMouse ? "#22FFFFFF" : "transparent"
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.label
                    color: "white"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.choose(modelData.placement)
                }
            }
        }
    }
}

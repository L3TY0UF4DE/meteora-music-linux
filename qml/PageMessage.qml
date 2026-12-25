import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Item {
    id: root
    anchors.fill: parent
    property string message: ""
    property bool busy: false
    property bool failed: false
    property string actionLabel: "Try Again"
    signal retryRequested()

    Column {
        anchors.centerIn: parent
        width: Math.min(520, parent.width - 80)
        spacing: 14

        BusyIndicator {
            anchors.horizontalCenter: parent.horizontalCenter
            running: root.busy
            visible: root.busy
            width: 34
            height: 34
        }
        Text {
            width: parent.width
            text: root.message
            color: root.failed ? "#FFD0B0" : Theme.textSecondary
            font.pixelSize: 15
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            lineHeight: 1.35
        }
        Rectangle {
            visible: root.failed
            width: 112; height: 36; radius: 18
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#2CA361FC"
            border.color: "#40CAA3FF"; border.width: 1
            Text {
                anchors.centerIn: parent
                text: root.actionLabel
                color: "white"
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.retryRequested()
            }
        }
    }
}

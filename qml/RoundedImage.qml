import QtQuick
import QtQuick.Effects

// An Image clipped to a rounded-rectangle alpha mask.
// Qt Quick's Rectangle.clip stays rectangular, so MultiEffect provides
// the smooth macOS-style artwork corners.
Item {
    id: root
    property string source: ""
    property int radius: 16
    property int fillMode: Image.PreserveAspectCrop
    property bool asynchronous: true
    property bool cache: true
    property alias imageStatus: image.status

    Image {
        id: image
        anchors.fill: parent
        source: root.source
        fillMode: root.fillMode
        asynchronous: root.asynchronous
        cache: root.cache
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: image
        maskEnabled: true
        maskSource: mask
        autoPaddingEnabled: false
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: "white"
        }
    }
}

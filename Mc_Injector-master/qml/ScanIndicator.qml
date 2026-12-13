import QtQuick
import McOverlay 1.0

Item {
    id: root
    property bool running: false
    property color color: Theme.accent
    implicitWidth: Theme.s(220)
    implicitHeight: Theme.s(4)
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.withAlpha(root.color, 0.16)
    }

    Rectangle {
        id: segment
        y: 0
        width: Math.max(Theme.s(40), root.width * 0.34)
        height: root.height
        radius: height / 2
        color: root.color
        visible: root.running

        SequentialAnimation on x {
            running: root.running
            loops: Animation.Infinite
            NumberAnimation {
                from: -segment.width
                to: root.width
                duration: 1050
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
            PauseAnimation { duration: 80 }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.color
        opacity: root.running ? 0 : 0.22
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
}

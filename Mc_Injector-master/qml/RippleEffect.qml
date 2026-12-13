import QtQuick
import QtQuick.Effects

Item {
    id: root

    property color rippleColor: "#FFFFFF"
    property real peakOpacity: 0.16
    property real cornerRadius: 0

    visible: ripple.opacity > 0.001

    function burst(atX, atY) {
        ripple.x = atX - ripple.width / 2
        ripple.y = atY - ripple.height / 2
        rippleAnimation.restart()
    }

    Item {
        id: rippleSource
        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            id: ripple
            width: 24
            height: width
            radius: width / 2
            antialiasing: true
            color: root.rippleColor
            opacity: 0
            scale: 0.1
            transformOrigin: Item.Center
        }
    }

    Rectangle {
        id: roundedMask
        width: root.width
        height: root.height
        radius: Math.min(root.cornerRadius, Math.min(width, height) / 2)
        color: "white"
        antialiasing: true
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: rippleSource
        maskEnabled: true
        maskSource: roundedMask
        autoPaddingEnabled: false
    }

    // Section 5.2: Click Ripple 260ms OutCubic
    ParallelAnimation {
        id: rippleAnimation

        NumberAnimation {
            target: ripple
            property: "scale"
            from: 0.1
            to: Math.max(2, Math.sqrt(root.width * root.width
                                     + root.height * root.height) * 2.15 / ripple.width)
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }

        SequentialAnimation {
            NumberAnimation {
                target: ripple
                property: "opacity"
                from: 0
                to: root.peakOpacity
                duration: 60
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: ripple
                property: "opacity"
                to: 0
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }
}

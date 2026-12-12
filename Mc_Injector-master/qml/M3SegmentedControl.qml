import QtQuick
import QtQuick.Layouts
import McOverlay 1.0

// Material Design 3 full-pill Segmented Control with smoothly sliding active
// capsule and animated leading checkmark.
Rectangle {
    id: root

    property var model: []
    property int currentIndex: 0
    property bool showCheckmark: true
    signal activated(int index)

    readonly property int itemCount: Math.max(1, model ? model.length : 0)
    readonly property real innerPad: 2
    readonly property real segmentWidth: Math.max(1, (width - innerPad * 2) / itemCount)

    implicitHeight: Theme.s(32)
    implicitWidth: Math.max(Theme.s(160), itemCount * Theme.s(76))
    radius: height / 2
    antialiasing: true
    color: Theme.surface0
    border.width: 1
    border.color: Theme.divider
    clip: true

    // Sliding active capsule (strictly bidirectional & interruptible)
    Rectangle {
        id: activePill
        x: root.innerPad + Math.max(0, Math.min(root.itemCount - 1, root.currentIndex)) * root.segmentWidth
        y: root.innerPad
        width: root.segmentWidth
        height: root.height - root.innerPad * 2
        radius: height / 2
        antialiasing: true
        color: Theme.accentContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.accent, Theme.dark ? 0.42 : 0.30)

        Behavior on x {
            NumberAnimation {
                duration: 195
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: 195
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: root.innerPad

        Repeater {
            model: root.model

            delegate: Item {
                id: seg
                required property int index
                required property var modelData
                readonly property string itemLabel: typeof modelData === "string"
                                                    ? modelData
                                                    : (modelData.label || "")
                readonly property bool selected: root.currentIndex === index
                property real hoverProgress: segMouse.containsMouse && !selected ? 1.0 : 0.0
                property real selectProgress: selected ? 1.0 : 0.0

                width: root.segmentWidth
                height: parent.height

                Behavior on hoverProgress {
                    NumberAnimation {
                        duration: 155
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                    }
                }
                Behavior on selectProgress {
                    NumberAnimation {
                        duration: 195
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.text
                    opacity: seg.hoverProgress * 0.07
                }

                Row {
                    anchors.centerIn: parent
                    spacing: root.showCheckmark ? Theme.s(4) * seg.selectProgress : 0

                    Canvas {
                        id: segCheck
                        visible: root.showCheckmark && seg.selectProgress > 0.05
                        width: root.showCheckmark ? Theme.s(12) * seg.selectProgress : 0
                        height: Theme.s(12)
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: seg.selectProgress
                        antialiasing: true
                        onWidthChanged: requestPaint()
                        onOpacityChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            if (width < 2) return
                            ctx.strokeStyle = Theme.onAccentContainer.toString()
                            ctx.lineWidth = Math.max(1.4, height * 0.14)
                            ctx.lineCap = "round"
                            ctx.lineJoin = "round"
                            ctx.beginPath()
                            ctx.moveTo(width * 0.16, height * 0.54)
                            ctx.lineTo(width * 0.42, height * 0.78)
                            ctx.lineTo(width * 0.86, height * 0.24)
                            ctx.stroke()
                        }
                        Connections {
                            target: Theme
                            function onThemeChanged() { segCheck.requestPaint() }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: seg.itemLabel
                        color: seg.selected ? Theme.onAccentContainer : Theme.subtext0
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(12)
                        font.weight: seg.selected ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.currentIndex !== seg.index) {
                            root.currentIndex = seg.index
                            root.activated(seg.index)
                        }
                    }
                }
            }
        }
    }
}

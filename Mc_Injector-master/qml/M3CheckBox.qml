import QtQuick
import McOverlay 1.0

Item {
    id: root

    property bool checked: false
    property string text: ""
    property real progress: checked ? 1.0 : 0.0
    property real hoverProgress: mouseArea.containsMouse && root.enabled ? 1.0 : 0.0
    property real pressProgress: mouseArea.pressed && root.enabled ? 1.0 : 0.0
    signal toggled()

    implicitWidth: Theme.s(18) + (text.length > 0 ? Theme.s(10) + labelText.implicitWidth : 0)
    implicitHeight: Math.max(Theme.s(22), labelText.implicitHeight)
    opacity: enabled ? 1.0 : 0.38
    activeFocusOnTab: true

    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked
    Accessible.onPressAction: if (enabled) toggle()

    function toggle() {
        checked = !checked
        toggled()
    }

    Keys.onSpacePressed: if (enabled) toggle()
    Keys.onReturnPressed: if (enabled) toggle()

    Behavior on progress {
        NumberAnimation {
            duration: 175
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Behavior on hoverProgress {
        NumberAnimation {
            duration: 155
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Behavior on pressProgress {
        NumberAnimation {
            duration: 115
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    onProgressChanged: checkCanvas.requestPaint()

    Item {
        id: boxWrap
        width: Theme.s(18)
        height: Theme.s(18)
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        // Circular hover/press halo
        Rectangle {
            width: Theme.s(32)
            height: width
            radius: width / 2
            anchors.centerIn: parent
            color: root.checked ? Theme.accent : Theme.text
            opacity: root.hoverProgress * 0.10 + root.pressProgress * 0.08
        }

        // Vector 18x18 rounded-5 checkbox
        Rectangle {
            id: box
            anchors.fill: parent
            radius: Theme.s(5)
            antialiasing: true
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, root.progress)
            border.width: root.progress < 0.99 ? 1.5 : 0
            border.color: root.hoverProgress > 0.1 ? Theme.accent : Theme.overlay0
            scale: 1.0 - root.pressProgress * 0.06

            Canvas {
                id: checkCanvas
                anchors.fill: parent
                antialiasing: true
                visible: root.progress > 0.02
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const p = Math.max(0, Math.min(1, root.progress))
                    if (p <= 0.01) return
                    const w = width
                    const h = height
                    const p0x = w * 0.22, p0y = h * 0.52
                    const p1x = w * 0.42, p1y = h * 0.72
                    const p2x = w * 0.78, p2y = h * 0.30
                    ctx.strokeStyle = Theme.onAccent.toString()
                    ctx.lineWidth = Math.max(1.8, w * 0.125)
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    ctx.beginPath()
                    ctx.moveTo(p0x, p0y)
                    if (p <= 0.42) {
                        const k = p / 0.42
                        ctx.lineTo(p0x + (p1x - p0x) * k, p0y + (p1y - p0y) * k)
                    } else {
                        const k = (p - 0.42) / 0.58
                        ctx.lineTo(p1x, p1y)
                        ctx.lineTo(p1x + (p2x - p1x) * k, p1y + (p2y - p1y) * k)
                    }
                    ctx.stroke()
                }
                Connections {
                    target: Theme
                    function onThemeChanged() { checkCanvas.requestPaint() }
                }
            }
        }
    }

    Text {
        id: labelText
        visible: root.text.length > 0
        anchors.left: boxWrap.right
        anchors.leftMargin: Theme.s(10)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.sp(13.5)
        font.weight: Font.Normal
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -3
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus()
            root.toggle()
        }
    }
}

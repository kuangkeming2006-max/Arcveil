import QtQuick
import McOverlay 1.0

Item {
    id: root

    property bool checked: false
    property real progress: checked ? 1.0 : 0.0
    property real hoverProgress: mouseArea.containsMouse && root.enabled ? 1.0 : 0.0
    property real pressProgress: mouseArea.pressed && root.enabled ? 1.0 : 0.0
    signal toggled()

    implicitWidth: Theme.s(44)
    implicitHeight: Theme.s(24)
    opacity: enabled ? 1.0 : 0.38
    activeFocusOnTab: true

    Accessible.role: Accessible.CheckBox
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
            duration: 190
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

    function mixColor(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        )
    }

    // Track (44x24 full pill)
    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        antialiasing: true
        color: root.mixColor(Theme.surface0, Theme.accent, root.progress)
        border.width: Math.max(0, (1.0 - root.progress) * 1.5)
        border.color: root.mixColor(Theme.overlay0, Theme.accent, root.hoverProgress * 0.45)

        // State layer on track
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.checked ? Theme.onAccent : Theme.text
            opacity: root.hoverProgress * 0.08 + root.pressProgress * 0.06
        }

        // Focus ring
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: height / 2
            color: "transparent"
            border.width: root.activeFocus ? 1.5 : 0
            border.color: Theme.accent
            opacity: root.activeFocus ? 0.75 : 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }

    // Thumb halo state layer
    readonly property real thumbDiameter: Theme.s(14) + Theme.s(4) * root.progress + Theme.s(1.5) * root.pressProgress
    readonly property real thumbCenterX: Theme.s(12) + (width - Theme.s(24)) * root.progress

    Rectangle {
        width: Theme.s(32)
        height: width
        radius: width / 2
        x: root.thumbCenterX - width / 2
        y: (root.height - height) / 2
        color: root.checked ? Theme.accent : Theme.text
        opacity: root.hoverProgress * 0.10 + root.pressProgress * 0.08
    }

    // Thumb (14px -> 18px) with inner vector checkmark
    Rectangle {
        id: thumb
        width: root.thumbDiameter
        height: root.thumbDiameter
        radius: width / 2
        antialiasing: true
        x: root.thumbCenterX - width / 2
        y: (root.height - height) / 2
        color: root.mixColor(Theme.subtext0, Theme.onAccent, root.progress)

        Canvas {
            id: checkCanvas
            anchors.fill: parent
            antialiasing: true
            visible: root.progress > 0.15
            opacity: Math.max(0, (root.progress - 0.15) / 0.85)
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const p = Math.max(0, Math.min(1, (root.progress - 0.18) / 0.82))
                if (p <= 0.01) return
                const w = width
                const h = height
                const p0x = w * 0.27, p0y = h * 0.52
                const p1x = w * 0.44, p1y = h * 0.69
                const p2x = w * 0.74, p2y = h * 0.34
                ctx.strokeStyle = Theme.accent.toString()
                ctx.lineWidth = Math.max(1.5, w * 0.115)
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

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus()
            root.toggle()
        }
    }
}

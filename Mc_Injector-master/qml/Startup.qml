import QtQuick
import QtQuick.Window

// Splash loads before McOverlay 1.0 singletons are registered, so it uses direct
// Catppuccin Latte / Mocha tokens matching ThemeManager.
Window {
    id: splash
    width: 396
    height: 264
    visible: true
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"
    title: "Arcveil — Loading"
    property bool darkTheme: false
    property bool completed: false
    property bool failed: false
    property string phaseText: "Starting Arcveil"
    onClosing: Lifecycle.requestExit("startup window close")

    readonly property color surfaceBg: darkTheme ? "#1e1e2e" : "#ffffff"
    readonly property color borderCol: darkTheme ? "#313244" : "#e2e5ee"
    readonly property color ink: darkTheme ? "#cdd6f4" : "#4c4f69"
    readonly property color subtext: darkTheme ? "#a6adc8" : "#6c6f85"
    readonly property color accent: darkTheme ? "#cba6f7" : "#8839ef"
    readonly property color accentContainer: darkTheme ? "#3b324e" : "#eee5fc"
    readonly property color trackBg: darkTheme ? "#313244" : "#eef0f6"

    opacity: completed ? 0 : 1
    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Timer { interval: 190; running: splash.completed; onTriggered: splash.visible = false }

    Rectangle {
        anchors.fill: parent
        radius: 16
        antialiasing: true
        color: splash.surfaceBg
        border.width: 1
        border.color: splash.borderCol
        clip: true

        // Subtle ambient corner tints
        Rectangle {
            width: 220; height: 220; radius: 110
            x: parent.width - 100; y: -90
            color: splash.accent
            opacity: splash.darkTheme ? 0.08 : 0.06
        }
        Rectangle {
            width: 180; height: 180; radius: 90
            x: -70; y: parent.height - 90
            color: splash.darkTheme ? "#94e2d5" : "#179299"
            opacity: splash.darkTheme ? 0.07 : 0.05
        }

        // Compact close button
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            width: 28; height: 28; radius: 8
            color: closeMouse.containsMouse ? (splash.darkTheme ? "#313244" : "#eef0f6") : "transparent"
            Behavior on color { ColorAnimation { duration: 150 } }
            Text {
                anchors.centerIn: parent
                text: "×"
                font.family: "Segoe UI"
                font.pixelSize: 18
                color: splash.subtext
            }
            MouseArea {
                id: closeMouse
                anchors.fill: parent
                enabled: !splash.completed
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Lifecycle.requestExit("startup close button")
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 12

            Rectangle {
                id: logo
                anchors.horizontalCenter: parent.horizontalCenter
                width: 58; height: 58; radius: 14
                antialiasing: true
                color: splash.accentContainer
                border.width: 1
                border.color: Qt.rgba(splash.accent.r, splash.accent.g, splash.accent.b, 0.30)

                Canvas {
                    anchors.centerIn: parent
                    width: 28; height: 28
                    antialiasing: true
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = splash.accent.toString()
                        ctx.lineWidth = 2.8
                        ctx.lineCap = "round"
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(4, 24)
                        ctx.lineTo(14, 4)
                        ctx.lineTo(24, 24)
                        ctx.stroke()
                        ctx.beginPath()
                        ctx.moveTo(8, 17)
                        ctx.lineTo(20, 17)
                        ctx.stroke()
                    }
                }

                SequentialAnimation on scale {
                    running: !splash.completed && !splash.failed
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.045; duration: 820; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 820; easing.type: Easing.InOutSine }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Arcveil"
                    color: splash.ink
                    font.family: "Segoe UI"
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12; height: 12; radius: 6
                    color: splash.accent
                    SequentialAnimation on scale {
                        running: !splash.completed && !splash.failed
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.12; duration: 750; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.94; duration: 750; easing.type: Easing.InOutSine }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 320
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: splash.phaseText
                font.family: "Segoe UI"
                font.pixelSize: 13
                color: splash.subtext
            }

            Rectangle {
                id: track
                anchors.horizontalCenter: parent.horizontalCenter
                width: 204; height: 4; radius: 2; clip: true
                visible: !splash.failed
                color: splash.trackBg
                Rectangle {
                    width: 68; height: 4; radius: 2; color: splash.accent
                    SequentialAnimation on x {
                        running: !splash.completed && !splash.failed
                        loops: Animation.Infinite
                        NumberAnimation {
                            from: -68; to: 204; duration: 1150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                        }
                    }
                }
            }
        }
    }
}

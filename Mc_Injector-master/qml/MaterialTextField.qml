import QtQuick
import QtQuick.Controls
import McOverlay 1.0

// Section 4.3: M3 TextField / SearchBar with strict 3-state bidirectional
// transition (idle input_bg -> hover surface2 -> focus input_focus + 1.5px accent),
// optional 18px vector search icon, fade-in clear button, and password reveal toggle.
TextField {
    id: control

    property color containerColor: Theme.inputBg
    property color focusContainerColor: Theme.inputFocus
    property color focusedColor: Theme.accent
    property color textColor: Theme.text
    property color placeholderColor: Theme.overlay0
    property bool searchMode: false
    property bool passwordToggle: false
    property bool passwordRevealed: false
    property bool pill: searchMode

    property real hoverProgress: hoverHandler.hovered && control.enabled ? 1.0 : 0.0
    property real focusProgress: control.activeFocus ? 1.0 : 0.0
    readonly property bool showClear: searchMode && control.text.length > 0

    echoMode: passwordToggle
              ? (passwordRevealed ? TextInput.Normal : TextInput.Password)
              : TextInput.Normal
    passwordCharacter: "●"

    implicitHeight: Theme.s(searchMode ? 36 : 38)
    leftPadding: searchMode ? Theme.s(36) : Theme.s(12)
    rightPadding: (showClear || passwordToggle) ? Theme.s(36) : Theme.s(12)
    topPadding: Theme.s(6)
    bottomPadding: Theme.s(6)
    color: textColor
    placeholderTextColor: placeholderColor
    selectionColor: Theme.accentContainer
    selectedTextColor: Theme.onAccentContainer
    font.family: Theme.fontFamily
    font.pixelSize: Theme.sp(13.5)
    verticalAlignment: TextInput.AlignVCenter
    selectByMouse: true

    Behavior on hoverProgress {
        NumberAnimation {
            duration: 155
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
    Behavior on focusProgress {
        NumberAnimation {
            duration: 160
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    function mixColor(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        )
    }

    HoverHandler { id: hoverHandler }

    // 18px vector search icon on left when searchMode is enabled
    Canvas {
        id: searchIcon
        visible: control.searchMode
        width: Theme.s(16)
        height: Theme.s(16)
        anchors.left: parent.left
        anchors.leftMargin: Theme.s(12)
        anchors.verticalCenter: parent.verticalCenter
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.strokeStyle = (control.activeFocus ? Theme.accent : Theme.subtext0).toString()
            ctx.lineWidth = Math.max(1.5, width * 0.11)
            ctx.lineCap = "round"
            ctx.beginPath()
            ctx.arc(width * 0.43, height * 0.43, width * 0.27, 0, Math.PI * 2)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(width * 0.64, height * 0.64)
            ctx.lineTo(width * 0.86, height * 0.86)
            ctx.stroke()
        }
        Connections {
            target: Theme
            function onThemeChanged() { searchIcon.requestPaint() }
        }
        Connections {
            target: control
            function onActiveFocusChanged() { searchIcon.requestPaint() }
        }
    }

    // Animated fade-in clear button for searchMode
    Rectangle {
        id: clearBtn
        visible: control.searchMode && opacity > 0.01
        opacity: control.showClear ? 1.0 : 0.0
        scale: control.showClear ? 1.0 : 0.78
        width: Theme.s(22)
        height: width
        radius: width / 2
        anchors.right: parent.right
        anchors.rightMargin: Theme.s(8)
        anchors.verticalCenter: parent.verticalCenter
        color: clearMouse.containsMouse ? Theme.hoverOverlay : "transparent"

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: "×"
            color: Theme.subtext0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sp(15)
            font.weight: Font.Medium
        }

        MouseArea {
            id: clearMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                control.text = ""
                control.forceActiveFocus()
            }
        }
    }

    // Built-in password reveal toggle (Section 3.3B)
    Rectangle {
        id: eyeBtn
        visible: control.passwordToggle && !control.searchMode
        width: Theme.s(26)
        height: Theme.s(26)
        radius: Theme.s(8)
        anchors.right: parent.right
        anchors.rightMargin: Theme.s(6)
        anchors.verticalCenter: parent.verticalCenter
        color: eyeMouse.containsMouse ? Theme.hoverOverlay : "transparent"
        Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: control.passwordRevealed ? "◉" : "◎"
            color: control.passwordRevealed ? Theme.accent : Theme.subtext0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sp(13)
        }

        MouseArea {
            id: eyeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: control.passwordRevealed = !control.passwordRevealed
        }

        ToolTip.visible: eyeMouse.containsMouse
        ToolTip.delay: 450
        ToolTip.text: control.passwordRevealed ? "Hide key" : "Show key"
    }

    background: Rectangle {
        radius: control.pill ? height / 2 : Theme.s(10)
        antialiasing: true
        readonly property color hoverFill: control.mixColor(control.containerColor, Theme.base, 0.35)
        color: control.mixColor(
                   control.mixColor(control.containerColor, hoverFill, control.hoverProgress),
                   control.focusContainerColor,
                   control.focusProgress)
        border.width: 1.0 + 0.5 * control.focusProgress
        border.color: control.mixColor(
                          control.mixColor(Theme.divider, Theme.surface2, control.hoverProgress),
                          control.focusedColor,
                          control.focusProgress)
    }
}

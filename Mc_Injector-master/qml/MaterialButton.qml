import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

// Section 4.2: Material Design 3 Button Family
// Variants: "filled" | "tonal" | "surface" | "outlined" | "ghost" | "tonal_danger" | "" (legacy filled prop)
// Desktop height ladder: compact (28px) / standard (34px) / prominent (40px)
Item {
    id: root

    property string text: "Button"
    property string iconText: ""
    property string variant: ""
    property bool filled: true
    property bool compact: false
    property bool prominent: false
    property bool pill: false
    property color containerColor: Theme.accent
    property color foregroundColor: filled ? Theme.onAccent : Theme.accent
    property color outlineColor: Theme.divider
    property string toolTip: ""
    signal clicked()

    readonly property string resolvedVariant: variant.length > 0
                                              ? variant
                                              : (filled ? "filled"
                                                 : (outlineColor.a === 0 ? "ghost" : "outlined"))

    readonly property color effectiveBg: {
        if (resolvedVariant === "filled") return containerColor
        if (resolvedVariant === "tonal") return Theme.accentContainer
        if (resolvedVariant === "surface") return Theme.surface0
        if (resolvedVariant === "tonal_danger") return Theme.redContainer
        return "transparent"
    }

    readonly property color effectiveFg: {
        if (variant.length > 0) {
            if (resolvedVariant === "filled") return Theme.onAccent
            if (resolvedVariant === "tonal") return Theme.onAccentContainer
            if (resolvedVariant === "surface") return Theme.text
            if (resolvedVariant === "outlined") return Theme.text
            if (resolvedVariant === "ghost") return Theme.accent
            if (resolvedVariant === "tonal_danger") return Theme.red
        }
        return foregroundColor
    }

    readonly property color effectiveBorder: {
        if (root.activeFocus) return Theme.accent
        if (resolvedVariant === "outlined")
            return variant.length > 0 ? Theme.divider : outlineColor
        if (resolvedVariant === "tonal_danger")
            return Theme.withAlpha(Theme.red, 0.25)
        if (resolvedVariant === "surface")
            return Theme.divider
        return "transparent"
    }

    readonly property real effectiveRadius: pill ? height / 2 : Theme.s(compact ? 8 : 10)
    property real hoverProgress: buttonMouse.containsMouse && root.enabled ? 1.0 : 0.0
    property real pressProgress: buttonMouse.pressed && root.enabled ? 1.0 : 0.0

    implicitWidth: Math.max(Theme.s(compact ? 42 : 84),
                            labelRow.implicitWidth + Theme.s(compact ? 20 : 28))
    implicitHeight: Theme.s(compact ? 28 : (prominent ? 40 : 34))
    enabled: true
    opacity: enabled ? 1.0 : 0.38
    scale: 1.0 - pressProgress * 0.02
    transformOrigin: Item.Center
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: if (root.enabled) root.clicked()

    Keys.onSpacePressed: if (enabled) clicked()
    Keys.onReturnPressed: if (enabled) clicked()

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

    Rectangle {
        id: container
        anchors.fill: parent
        radius: root.effectiveRadius
        antialiasing: true
        color: root.effectiveBg
        border.width: root.activeFocus ? 1.5 : (root.effectiveBorder.a > 0.01 ? 1 : 0)
        border.color: root.effectiveBorder

        // M3 State Layer (Hover 8%, Pressed 14%) without mutating base color
        Rectangle {
            anchors.fill: parent
            radius: container.radius
            color: root.resolvedVariant === "filled" ? Theme.onAccent : root.effectiveFg
            opacity: root.hoverProgress * 0.08 + root.pressProgress * 0.06
        }

        RippleEffect {
            id: ripple
            anchors.fill: parent
            rippleColor: root.resolvedVariant === "filled" ? Theme.onAccent : root.effectiveFg
            peakOpacity: 0.15
            cornerRadius: container.radius
        }

        RowLayout {
            id: labelRow
            anchors.centerIn: parent
            spacing: Theme.s(6)

            Text {
                visible: root.iconText.length > 0
                text: root.iconText
                color: root.effectiveFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(root.compact ? 13 : 14.5)
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                visible: !root.compact || root.text.length > 0
                text: root.text
                color: root.effectiveFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(root.compact ? 12 : 13)
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            enabled: root.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function(mouse) {
                root.forceActiveFocus()
                ripple.burst(mouse.x, mouse.y)
            }
            onClicked: root.clicked()
        }
    }

    ToolTip.visible: toolTip.length > 0 && buttonMouse.containsMouse
    ToolTip.text: toolTip
    ToolTip.delay: 550
}

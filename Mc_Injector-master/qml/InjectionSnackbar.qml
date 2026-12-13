import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

// Section 5.2: Snackbar with bidirectional 6px vertical float + opacity fade (200ms OutCubic)
Popup {
    required property var host
    property alias closeTimer: snackbarCloseTimer

    Timer {
        id: snackbarCloseTimer
        interval: 5400
        repeat: false
        onTriggered: injectionSnackbar.close()
    }

    id: injectionSnackbar
    parent: Overlay.overlay
    readonly property real targetY: parent.height - height - Theme.s(76)
    x: Math.round((parent.width - width) / 2)
    y: targetY
    width: Math.min(Theme.s(480), host.width - Theme.s(48))
    height: Theme.s(60)
    padding: 0
    modal: false
    focus: false
    closePolicy: Popup.CloseOnEscape

    background: Rectangle {
        radius: Theme.s(12)
        antialiasing: true
        color: Theme.dark ? Theme.surface0 : Theme.text
        border.width: 1
        border.color: Theme.dark ? Theme.divider : Theme.withAlpha(Theme.base, 0.14)
    }

    contentItem: RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.s(14)
        anchors.rightMargin: Theme.s(10)
        spacing: Theme.s(12)

        Rectangle {
            Layout.preferredWidth: Theme.s(30)
            Layout.preferredHeight: Theme.s(30)
            radius: Theme.s(8)
            color: Theme.greenContainer
            Text {
                anchors.centerIn: parent
                text: "✓"
                color: Theme.onGreenContainer
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(15)
                font.weight: Font.Bold
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: "Injection complete"
                color: Theme.dark ? Theme.text : Theme.base
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(13)
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: "Overlay active · Press "
                      + host.menuHotkeyLabel(OverlayManager.menuHotkey)
                      + " for Click GUI"
                color: Theme.dark ? Theme.subtext0 : Theme.withAlpha(Theme.base, 0.78)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(11.5)
                elide: Text.ElideRight
            }
        }

        MaterialButton {
            compact: true
            variant: "ghost"
            text: "Dismiss"
            foregroundColor: Theme.dark ? Theme.accent : Theme.accentContainer
            onClicked: {
                snackbarCloseTimer.stop()
                injectionSnackbar.close()
            }
        }
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
            NumberAnimation {
                property: "y"
                from: injectionSnackbar.targetY + 6
                to: injectionSnackbar.targetY
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }

    exit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
            NumberAnimation {
                property: "y"
                from: injectionSnackbar.targetY
                to: injectionSnackbar.targetY + 6
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }
}

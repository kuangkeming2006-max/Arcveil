import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

Popup {
    required property var host
    signal confirmAttach(int pid)

    id: attachDialog
    objectName: "attachDialog"
    onOpened: Lifecycle.record("attach dialog opened")
    onClosed: Lifecycle.record("attach dialog closed")
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(Theme.s(460), host.width - Theme.s(64))
    height: dialogContent.implicitHeight + Theme.s(44)
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 0

    Overlay.modal: Rectangle {
        color: Theme.scrim
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }

    background: Rectangle {
        radius: Theme.s(14)
        antialiasing: true
        color: Theme.base
        border.width: 1
        border.color: Theme.divider
    }

    contentItem: ColumnLayout {
        id: dialogContent
        anchors.fill: parent
        anchors.margins: Theme.s(22)
        spacing: Theme.s(14)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(12)
            Rectangle {
                Layout.preferredWidth: Theme.s(40)
                Layout.preferredHeight: Theme.s(40)
                radius: Theme.s(10)
                color: Theme.accentContainer
                Text {
                    anchors.centerIn: parent
                    text: "↗"
                    color: Theme.onAccentContainer
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(18)
                    font.weight: Font.Bold
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: "Load native in-game overlay?"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(16)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: "Verified pre-injection mapping check"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12)
                }
            }
        }

        // Target process summary chip
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: targetInfoCol.implicitHeight + Theme.s(20)
            radius: Theme.s(10)
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider

            ColumnLayout {
                id: targetInfoCol
                anchors.fill: parent
                anchors.margins: Theme.s(10)
                spacing: Theme.s(4)
                Text {
                    Layout.fillWidth: true
                    text: host.pendingProcess.windowTitle || "Selected Java process"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(13.5)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    text: "PID " + (host.pendingProcess.pid || "—")
                    color: Theme.overlay0
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(11.5)
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Arcveil first tries the official JVM Attach API, falling back to a visible LoadLibraryW loader when needed. No Mod JAR is copied into the game."
            color: Theme.subtext0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sp(12)
            wrapMode: Text.WordWrap
            lineHeight: 1.4
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.s(4)
            spacing: Theme.s(8)
            Item { Layout.fillWidth: true }
            MaterialButton {
                text: "Cancel"
                variant: "ghost"
                onClicked: attachDialog.close()
            }
            MaterialButton {
                text: OverlayManager.busy ? "Attaching…" : "Load DLL"
                iconText: "↗"
                variant: "filled"
                enabled: !OverlayManager.busy
                onClicked: attachDialog.confirmAttach(host.pendingProcess.pid || 0)
            }
        }
    }

    // Bidirectional 200ms OutCubic modal enter/exit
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
                property: "scale"
                from: 0.94
                to: 1.0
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
                duration: 160
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
            NumberAnimation {
                property: "scale"
                from: 1.0
                to: 0.94
                duration: 160
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }
}

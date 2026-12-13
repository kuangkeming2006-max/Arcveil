import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

// Compact bottom status & primary action bar integrated at the foot of the workspace card.
Rectangle {
    required property var host
    signal attachRequested(int pid)

    id: actionBar
    height: Theme.s(58)
    color: Theme.mantle

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.divider
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.s(20)
        anchors.rightMargin: Theme.s(20)
        spacing: Theme.s(12)

        Rectangle {
            Layout.preferredWidth: Theme.s(8)
            Layout.preferredHeight: Theme.s(8)
            radius: width / 2
            color: OverlayManager.rendererActive ? Theme.green
                   : (host.activeTargetPid !== 0 ? Theme.accent : Theme.overlay0)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                text: host.activeTargetPid === 0
                      ? "No Java process selected"
                      : "Target PID " + host.activeTargetPid + " · " + host.activeTargetTitle
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(13)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: "Last scan · " + ProcessScanner.lastRefresh
                color: Theme.overlay0
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.sp(11)
            }
        }

        MaterialButton {
            readonly property bool selectedIsSession:
                ProcessScanner.selectedPid !== 0
                && ProcessScanner.selectedPid === OverlayManager.targetPid
                && host.sessionAvailable
            text: OverlayManager.busy ? "Attaching…" : "Attach native overlay"
            iconText: "↗"
            variant: "filled"
            pill: true
            visible: host.activeRoute === "scanner"
                     && ProcessScanner.selectedPid !== 0 && !selectedIsSession
            enabled: !OverlayManager.busy
            onClicked: actionBar.attachRequested(ProcessScanner.selectedPid)
        }
    }
}

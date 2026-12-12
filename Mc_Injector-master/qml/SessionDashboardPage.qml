import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

Item {
    required property var host
    signal browseRequested()
    signal attachRequested(int pid)
    signal detachRequested()
    signal cancelAttachRequested()

    id: sessionPage

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.s(20)
        anchors.rightMargin: Theme.s(20)
        anchors.topMargin: Theme.s(18)
        anchors.bottomMargin: Theme.s(14)
        spacing: Theme.s(14)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: "Session overview"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(18)
                font.weight: Font.DemiBold
            }
            Text {
                text: "Review the active JVM target, injection phases, diagnostics, and overlay switches."
                color: Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(12.5)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.s(14)

            // Primary Session Control Card (mantle)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 2
                Layout.minimumWidth: 400
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.mantle
                border.width: 1
                border.color: Theme.divider

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.s(18)
                    spacing: Theme.s(14)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(12)
                        Rectangle {
                            Layout.preferredWidth: Theme.s(44)
                            Layout.preferredHeight: Theme.s(44)
                            radius: Theme.s(12)
                            color: OverlayManager.rendererActive ? Theme.greenContainer
                                   : (OverlayManager.attached || OverlayManager.busy
                                      ? Theme.yellowContainer : Theme.surface0)
                            Text {
                                anchors.centerIn: parent
                                text: OverlayManager.rendererActive ? "✓"
                                      : (OverlayManager.attached || OverlayManager.busy ? "…" : "—")
                                color: OverlayManager.rendererActive ? Theme.onGreenContainer
                                       : (OverlayManager.attached || OverlayManager.busy
                                          ? Theme.onYellowContainer : Theme.overlay0)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(19)
                                font.weight: Font.Bold
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: host.activeTargetPid !== 0
                                      ? host.activeTargetTitle : "No active target"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(15.5)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                            Text {
                                text: host.activeTargetPid !== 0
                                      ? "PID " + host.activeTargetPid
                                      : "Attach from the scanner to begin"
                                color: Theme.overlay0
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.sp(12)
                            }
                        }
                        Rectangle {
                            Layout.preferredHeight: Theme.s(22)
                            Layout.preferredWidth: statePillLabel.implicitWidth + Theme.s(14)
                            radius: Theme.s(6)
                            color: OverlayManager.rendererActive ? Theme.greenContainer
                                   : (OverlayManager.state === OverlayManager.Error ? Theme.redContainer
                                      : (OverlayManager.attached || OverlayManager.busy
                                         ? Theme.yellowContainer : Theme.surface0))
                            Text {
                                id: statePillLabel
                                anchors.centerIn: parent
                                text: OverlayManager.rendererActive ? "LIVE"
                                      : (OverlayManager.state === OverlayManager.Error ? "ERROR"
                                         : (OverlayManager.busy ? "ATTACHING"
                                            : (OverlayManager.attached ? "WAITING GL" : "DISCONNECTED")))
                                color: OverlayManager.rendererActive ? Theme.onGreenContainer
                                       : (OverlayManager.state === OverlayManager.Error ? Theme.onRedContainer
                                          : (OverlayManager.attached || OverlayManager.busy
                                             ? Theme.onYellowContainer : Theme.subtext0))
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(10.5)
                                font.weight: Font.Bold
                                font.letterSpacing: 0.5
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Theme.divider
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(6)
                        Text {
                            Layout.fillWidth: true
                            text: OverlayManager.rendererActive
                                  ? "In-game OpenGL renderer active"
                                  : (OverlayManager.attached ? "Waiting for next OpenGL frame"
                                     : (OverlayManager.busy ? "Loading native agent…" : "Agent not connected"))
                            color: OverlayManager.rendererActive ? Theme.green : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(13.5)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: OverlayManager.statusMessage
                            color: Theme.subtext0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(12)
                            wrapMode: Text.WordWrap
                        }

                        // Injection phase progress
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Theme.s(4)
                            spacing: Theme.s(6)
                            visible: host.injectionInProgress

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.s(8)
                                Text {
                                    Layout.fillWidth: true
                                    text: host.injectionPhaseLabel
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                    font.weight: Font.DemiBold
                                }
                                Rectangle {
                                    Layout.preferredHeight: Theme.s(20)
                                    Layout.preferredWidth: phaseBadge.implicitWidth + Theme.s(12)
                                    radius: Theme.s(5)
                                    color: Theme.tertiaryContainer
                                    Text {
                                        id: phaseBadge
                                        anchors.centerIn: parent
                                        text: "PHASE " + host.injectionPhaseNumber + "/6"
                                        color: Theme.onTertiaryContainer
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: Theme.sp(10)
                                        font.weight: Font.Bold
                                    }
                                }
                            }

                            Rectangle {
                                id: injectionProgressTrack
                                Layout.fillWidth: true
                                Layout.preferredHeight: Theme.s(5)
                                radius: height / 2
                                color: Theme.surface0
                                clip: true

                                Rectangle {
                                    width: injectionProgressTrack.width * host.injectionPhaseProgress
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.accent
                                    Behavior on width {
                                        NumberAnimation {
                                            duration: 280
                                            easing.type: Easing.BezierSpline
                                            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                        }
                                    }
                                }

                                Rectangle {
                                    id: openGlProgressSweep
                                    visible: host.waitingForOpenGL
                                    width: Math.max(Theme.s(52), injectionProgressTrack.width * 0.22)
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.tertiary

                                    NumberAnimation on x {
                                        running: openGlProgressSweep.visible
                                        loops: Animation.Infinite
                                        from: -openGlProgressSweep.width
                                        to: injectionProgressTrack.width
                                        duration: 1200
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: OverlayManager.renderer.length > 0
                            text: "Renderer · " + OverlayManager.renderer
                            color: Theme.accent
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.sp(11.5)
                            font.weight: Font.Medium
                        }

                        // Semantic error banner
                        Rectangle {
                            Layout.fillWidth: true
                            visible: OverlayManager.errorDetail.length > 0
                            implicitHeight: errorLabel.implicitHeight + Theme.s(16)
                            radius: Theme.s(10)
                            color: Theme.redContainer
                            border.width: 1
                            border.color: Theme.withAlpha(Theme.red, 0.35)
                            Text {
                                id: errorLabel
                                anchors.fill: parent
                                anchors.margins: Theme.s(8)
                                text: OverlayManager.errorCode + ": " + OverlayManager.errorDetail
                                color: Theme.onRedContainer
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    // Section 3.3C Horizontal Toggle Rows with M3Switch
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: togglesCol.implicitHeight + Theme.s(20)
                        radius: Theme.s(12)
                        color: Theme.base
                        border.width: 1
                        border.color: Theme.divider

                        ColumnLayout {
                            id: togglesCol
                            anchors.fill: parent
                            anchors.margins: Theme.s(12)
                            spacing: Theme.s(10)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.s(12)
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: "Overlay visible"
                                        color: Theme.text
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(13.5)
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        text: "Render Dear ImGui before Minecraft swaps its OpenGL frame"
                                        color: Theme.subtext0
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(12)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                                M3Switch {
                                    checked: OverlayManager.overlayEnabled
                                    enabled: OverlayManager.attached
                                    onToggled: OverlayManager.overlayEnabled = checked
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Theme.divider
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.s(12)
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: "Interactive mode"
                                        color: Theme.text
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(13.5)
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        text: "Capture input in ImGui; turn off to pass all input to the game"
                                        color: Theme.subtext0
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(12)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                                M3Switch {
                                    checked: OverlayManager.interactive
                                    enabled: OverlayManager.attached
                                    onToggled: OverlayManager.interactive = checked
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(8)

                        MaterialButton {
                            visible: OverlayManager.state === OverlayManager.Error
                            text: "Retry attach"
                            iconText: "↻"
                            variant: "filled"
                            enabled: OverlayManager.targetPid !== 0 && !OverlayManager.busy
                            onClicked: sessionPage.attachRequested(OverlayManager.targetPid)
                        }

                        MaterialButton {
                            visible: OverlayManager.state === OverlayManager.Error
                            text: "Browse processes"
                            iconText: "⌕"
                            variant: "outlined"
                            enabled: !OverlayManager.busy
                            onClicked: sessionPage.browseRequested()
                        }

                        MaterialButton {
                            text: OverlayManager.rendererActive ? "Detach" : "Cancel Attach"
                            iconText: "×"
                            variant: "tonal_danger"
                            enabled: OverlayManager.attached
                            visible: OverlayManager.attached
                            onClicked: {
                                if (OverlayManager.rendererActive) sessionPage.detachRequested()
                                else sessionPage.cancelAttachRequested()
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
            }

            // Right TextGUI Live Preview Panel (always deep Mocha canvas so bright HUD colors pop)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 236
                radius: Theme.s(14)
                antialiasing: true
                color: "#181825"
                border.width: 1
                border.color: "#313244"
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.s(18)
                    spacing: Theme.s(16)

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "TEXTGUI PREVIEW"
                            color: "#a6adc8"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(10.5)
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredHeight: Theme.s(20)
                            Layout.preferredWidth: previewTag.implicitWidth + Theme.s(10)
                            radius: Theme.s(5)
                            color: OverlayManager.textGuiEnabled ? "#26a6e3a1" : "#313244"
                            Text {
                                id: previewTag
                                anchors.centerIn: parent
                                text: OverlayManager.textGuiEnabled ? "ON" : "OFF"
                                color: OverlayManager.textGuiEnabled ? "#a6e3a1" : "#a6adc8"
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.sp(10)
                                font.weight: Font.Bold
                            }
                        }
                    }

                    TextGuiPreview {
                        Layout.fillWidth: true
                        modules: OverlayManager.textGuiModules.concat(Blacklist.panelEnabled ? ["Blacklist"] : [])
                        textColor: OverlayManager.textGuiColor
                        alignment: OverlayManager.textGuiAlignment
                        verticalLine: OverlayManager.textGuiVerticalLine
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: OverlayManager.textGuiEnabled
                              ? "Live settings synchronized with in-game HUD"
                              : "Preview only · TextGUI is currently disabled"
                        color: "#6c7086"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(11.5)
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick3D
import QtQuick.Effects
import McOverlay 1.0

Item {
    id: root
    property color surfaceColor: Theme.mantle
    property color textColor: Theme.text
    property color secondaryTextColor: Theme.subtext0
    property color primaryColor: Theme.accent
    property real modelYaw: 25
    property real cameraDistance: 66

    readonly property real healthRatio: OverlayManager.playerMaxHealth > 0
                                        ? Math.max(0, Math.min(1, OverlayManager.playerHealth / OverlayManager.playerMaxHealth))
                                        : 0

    WheelPage {
        pageWheelEnabled: !skinMouse.containsMouse
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + Theme.s(40)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: content
            x: Math.round((parent.width - width) / 2)
            y: Theme.s(18)
            width: Math.min(parent.width - Theme.s(40), 1080)
            spacing: Theme.s(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Player status"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(18)
                    font.weight: Font.DemiBold
                }
                Text {
                    text: "Live local-player identity, health telemetry, and interactive 3D skin preview"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12.5)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.s(470)
                spacing: Theme.s(14)

                // 3D Skin Showcase with strict 14px rounded mask (no corner bleed)
                Item {
                    id: skinCard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 420

                    Item {
                        id: skinCardSource
                        anchors.fill: parent
                        visible: false
                        layer.enabled: true

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.s(14)
                            color: "#11111b"
                        }

                        View3D {
                            id: skinView
                            anchors.fill: parent
                            anchors.margins: 2
                            renderMode: View3D.Offscreen
                            environment: SceneEnvironment {
                                backgroundMode: SceneEnvironment.Color
                                clearColor: "#11111b"
                                antialiasingMode: SceneEnvironment.MSAA
                                antialiasingQuality: SceneEnvironment.VeryHigh
                            }

                            PerspectiveCamera {
                                id: camera
                                position: Qt.vector3d(0, 17, root.cameraDistance)
                                clipFar: 200
                                fieldOfView: 30
                            }
                            DirectionalLight { eulerRotation.x: -28; eulerRotation.y: -35; brightness: 1.25; castsShadow: true }
                            DirectionalLight { eulerRotation.x: 25; eulerRotation.y: 145; brightness: 0.55; color: Theme.accent }

                            SkinAvatar {
                                id: playerModel
                                textureSource: SkinProfile.skinUrl
                                slim: SkinProfile.slim
                                visible: textureSource.toString().length > 0
                                eulerRotation: Qt.vector3d(-7, root.modelYaw, 0)
                            }

                            Timer {
                                interval: 16
                                repeat: true
                                running: !skinMouse.dragging && SkinProfile.skinUrl.length > 0
                                onTriggered: root.modelYaw = (root.modelYaw + 0.32) % 360
                            }
                        }
                    }

                    Rectangle {
                        id: skinCardMask
                        anchors.fill: parent
                        radius: Theme.s(14)
                        color: "white"
                        antialiasing: true
                        visible: false
                        layer.enabled: true
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: skinCardSource
                        maskEnabled: true
                        maskSource: skinCardMask
                        autoPaddingEnabled: false
                    }

                    // Crisp 1px border ring above the masked View3D
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.s(14)
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.divider
                    }

                    MouseArea {
                        id: skinMouse
                        hoverEnabled: true
                        preventStealing: true
                        anchors.fill: parent
                        property real previousX: 0
                        property bool dragging: pressed
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onPressed: mouse => previousX = mouse.x
                        onPositionChanged: mouse => {
                            if (!pressed) return
                            root.modelYaw += (mouse.x - previousX) * 0.65
                            previousX = mouse.x
                        }
                        onWheel: wheel => root.cameraDistance = Math.max(48, Math.min(92,
                                                                                     root.cameraDistance - wheel.angleDelta.y / 30))
                    }

                    BusyIndicator { anchors.centerIn: parent; running: SkinProfile.loading; visible: running }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.s(12)
                        height: Theme.s(24)
                        width: hintText.implicitWidth + Theme.s(18)
                        radius: height / 2
                        color: "#CC181825"
                        border.width: 1
                        border.color: "#313244"
                        Text {
                            id: hintText
                            anchors.centerIn: parent
                            text: SkinProfile.skinUrl.length > 0
                                  ? "Drag to rotate · Scroll to zoom"
                                  : (SkinProfile.errorMessage || "Waiting for player identity")
                            color: "#a6adc8"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(11)
                        }
                    }
                }

                // Right Telemetry Card (mantle)
                Rectangle {
                    Layout.preferredWidth: Theme.s(336)
                    Layout.fillHeight: true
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
                            readonly property string pName: SkinProfile.displayName || OverlayManager.playerName || "Waiting for Minecraft"
                            Rectangle {
                                Layout.preferredWidth: Theme.s(42)
                                Layout.preferredHeight: Theme.s(42)
                                radius: Theme.s(10)
                                color: Theme.avatarBg(parent.pName)
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.parent.pName.charAt(0).toUpperCase()
                                    color: Theme.avatarFg(parent.parent.pName)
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
                                    text: parent.parent.pName
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(16)
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    Layout.preferredHeight: Theme.s(20)
                                    Layout.preferredWidth: matchPillTxt.implicitWidth + Theme.s(12)
                                    radius: Theme.s(5)
                                    color: OverlayManager.matchActive ? Theme.greenContainer : Theme.surface0
                                    Text {
                                        id: matchPillTxt
                                        anchors.centerIn: parent
                                        text: OverlayManager.matchActive ? "BED WARS MATCH" : "LOBBY / IDLE"
                                        color: OverlayManager.matchActive ? Theme.onGreenContainer : Theme.subtext0
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(10)
                                        font.weight: Font.Bold
                                        font.letterSpacing: 0.5
                                    }
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                        // Health Block
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.s(6)
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "Health"
                                    color: Theme.subtext0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                    font.weight: Font.Medium
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: OverlayManager.gameStateAvailable
                                          ? Number(OverlayManager.playerHealth).toFixed(1) + " / " + Number(OverlayManager.playerMaxHealth).toFixed(1) + " HP"
                                          : "—"
                                    color: Theme.text
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(13)
                                    font.weight: Font.DemiBold
                                }
                            }
                            Rectangle {
                                id: healthTrack
                                Layout.fillWidth: true
                                Layout.preferredHeight: Theme.s(7)
                                radius: height / 2
                                color: Theme.surface0
                                clip: true
                                Rectangle {
                                    width: healthTrack.width * root.healthRatio
                                    height: parent.height
                                    radius: parent.radius
                                    color: root.healthRatio > 0.55 ? Theme.green
                                           : (root.healthRatio > 0.25 ? Theme.yellow : Theme.red)
                                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                        // Entity ID & Coordinates tiles
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: entityRow.implicitHeight + Theme.s(16)
                            radius: Theme.s(10)
                            color: Theme.base
                            border.width: 1
                            border.color: Theme.divider
                            RowLayout {
                                id: entityRow
                                anchors.fill: parent
                                anchors.margins: Theme.s(8)
                                Text {
                                    text: "Entity ID"
                                    color: Theme.subtext0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: OverlayManager.gameStateAvailable ? String(OverlayManager.playerEntityId) : "—"
                                    color: Theme.text
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(13)
                                    font.weight: Font.DemiBold
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: posCol.implicitHeight + Theme.s(16)
                            radius: Theme.s(10)
                            color: Theme.base
                            border.width: 1
                            border.color: Theme.divider
                            ColumnLayout {
                                id: posCol
                                anchors.fill: parent
                                anchors.margins: Theme.s(8)
                                spacing: Theme.s(4)
                                Text {
                                    text: "World coordinates (X, Y, Z)"
                                    color: Theme.subtext0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: OverlayManager.gameStateAvailable
                                          ? Number(OverlayManager.playerX).toFixed(2) + ",  "
                                            + Number(OverlayManager.playerY).toFixed(2) + ",  "
                                            + Number(OverlayManager.playerZ).toFixed(2)
                                          : "—"
                                    color: Theme.text
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(12.5)
                                    font.weight: Font.Medium
                                    wrapMode: Text.WrapAnywhere
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }
    }
}

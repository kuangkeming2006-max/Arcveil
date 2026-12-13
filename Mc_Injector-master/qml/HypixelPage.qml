import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

Item {
    required property var host

    WheelPage {
        anchors.fill: parent
        contentWidth: width
        contentHeight: hypixelContent.implicitHeight + Theme.s(40)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: hypixelContent
            x: Math.round((parent.width - width) / 2)
            y: Theme.s(18)
            width: Math.min(parent.width - Theme.s(40), 1040)
            spacing: Theme.s(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "Hypixel API"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(18)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: "Bed Wars statistics queried asynchronously through the official Hypixel API"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12.5)
                    wrapMode: Text.WordWrap
                }
            }

            // Semantic match status strip (fully theme-aware in Latte/Warm/Frappe/Mocha)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: matchStatusRow.implicitHeight + Theme.s(24)
                radius: Theme.s(12)
                antialiasing: true
                color: OverlayManager.matchActive ? Theme.greenContainer : Theme.mantle
                border.width: 1
                border.color: OverlayManager.matchActive
                              ? Theme.withAlpha(Theme.green, 0.35)
                              : Theme.divider

                Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                RowLayout {
                    id: matchStatusRow
                    anchors.fill: parent
                    anchors.margins: Theme.s(12)
                    spacing: Theme.s(12)

                    Rectangle {
                        Layout.preferredWidth: Theme.s(34)
                        Layout.preferredHeight: Theme.s(34)
                        radius: Theme.s(9)
                        color: OverlayManager.matchActive ? Theme.green : Theme.surface0
                        Text {
                            anchors.centerIn: parent
                            text: OverlayManager.matchActive ? "✓" : "Ⅱ"
                            color: OverlayManager.matchActive ? Theme.onAccent : Theme.subtext0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(14)
                            font.weight: Font.Bold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: "Automatic match lookup"
                            color: OverlayManager.matchActive ? Theme.onGreenContainer : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(13.5)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: OverlayManager.matchActive
                                  ? "Bed Wars team roster detected · queued players are queried once"
                                  : "Paused outside a Bed Wars match · no automatic API traffic"
                            color: OverlayManager.matchActive ? Theme.onGreenContainer : Theme.subtext0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(12)
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: Theme.s(22)
                        Layout.preferredWidth: keyBadgeText.implicitWidth + Theme.s(14)
                        radius: Theme.s(6)
                        color: ApiKeys.configured ? Theme.greenContainer : Theme.redContainer
                        Text {
                            id: keyBadgeText
                            anchors.centerIn: parent
                            text: ApiKeys.configured ? "KEY READY" : "KEY REQUIRED"
                            color: ApiKeys.configured ? Theme.onGreenContainer : Theme.onRedContainer
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(10.5)
                            font.weight: Font.Bold
                            font.letterSpacing: 0.5
                        }
                    }
                }
            }

            HypixelStatsCard {
                Layout.fillWidth: true
                primaryColor: host.primaryColor
                textColor: host.textColor
                secondaryTextColor: host.secondaryTextColor
                surfaceColor: host.surfaceElevatedColor
                outlineColor: host.outlineVariantColor
            }
        }
    }
}

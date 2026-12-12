import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

WheelPage {
    id: root
    required property color backgroundColor
    required property color surfaceColor
    required property color surfaceVariant
    required property color textColor
    required property color secondaryTextColor
    required property color primaryColor
    required property color primaryForegroundColor
    required property color outlineVariantColor

    contentWidth: width
    contentHeight: content.implicitHeight + Theme.s(40)
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    ColumnLayout {
        id: content
        x: Math.round((parent.width - width) / 2)
        y: Theme.s(18)
        width: Math.min(root.width - Theme.s(40), 1040)
        spacing: Theme.s(12)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                text: "Profiles & config"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(18)
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                text: "Save the complete in-game feature surface and restore it as one profile."
                color: Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(12.5)
                wrapMode: Text.WordWrap
            }
        }

        // Auto-save card with M3Switch (Section 3.3C)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: autoSaveRow.implicitHeight + Theme.s(28)
            radius: Theme.s(14)
            antialiasing: true
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider

            RowLayout {
                id: autoSaveRow
                anchors.fill: parent
                anchors.margins: Theme.s(14)
                spacing: Theme.s(14)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Automatic save"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(14)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: OverlayManager.activeConfig.length > 0
                              ? "Changes update “" + OverlayManager.activeConfig + "” after a short debounce."
                              : "Enabling creates an Auto Save profile for the current settings."
                        color: Theme.subtext0
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(12)
                        wrapMode: Text.WordWrap
                    }
                }
                M3Switch {
                    checked: OverlayManager.configAutoSave
                    onToggled: OverlayManager.configAutoSave = checked
                }
            }
        }

        // Save current settings card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: saveCardCol.implicitHeight + Theme.s(28)
            radius: Theme.s(14)
            antialiasing: true
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider

            ColumnLayout {
                id: saveCardCol
                anchors.fill: parent
                anchors.margins: Theme.s(14)
                spacing: Theme.s(10)
                Text {
                    text: "Save current settings"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(14)
                    font.weight: Font.DemiBold
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.s(8)
                    MaterialTextField {
                        id: configName
                        Layout.fillWidth: true
                        placeholderText: "New profile name"
                        maximumLength: 32
                        onAccepted: if (OverlayManager.saveConfig(text)) text = ""
                    }
                    MaterialButton {
                        text: "Save profile"
                        variant: "filled"
                        enabled: configName.text.trim().length > 0
                        onClicked: if (OverlayManager.saveConfig(configName.text))
                                       configName.text = ""
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.s(4)
            Text {
                text: "SAVED PROFILES"
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(11)
                font.weight: Font.Bold
                font.letterSpacing: 0.9
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredHeight: Theme.s(20)
                Layout.preferredWidth: savedCountLabel.implicitWidth + Theme.s(12)
                radius: Theme.s(5)
                color: Theme.surface0
                Text {
                    id: savedCountLabel
                    anchors.centerIn: parent
                    text: OverlayManager.configNames.length + " saved"
                    color: Theme.subtext0
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(11)
                }
            }
        }

        Repeater {
            model: OverlayManager.configNames
            delegate: Rectangle {
                required property string modelData
                readonly property bool isActive: OverlayManager.activeConfig === modelData
                Layout.fillWidth: true
                implicitHeight: profileRow.implicitHeight + Theme.s(24)
                radius: Theme.s(12)
                antialiasing: true
                color: isActive ? Theme.accentContainer : Theme.mantle
                border.width: isActive ? 1.5 : 1
                border.color: isActive
                              ? Theme.accent
                              : (profileMouse.hovered ? Theme.surface2 : Theme.divider)

                Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.text
                    opacity: profileMouse.hovered && !isActive ? 0.05 : 0
                    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                }

                RowLayout {
                    id: profileRow
                    anchors.fill: parent
                    anchors.margins: Theme.s(12)
                    spacing: Theme.s(12)

                    Rectangle {
                        Layout.preferredWidth: Theme.s(36)
                        Layout.preferredHeight: Theme.s(36)
                        radius: Theme.s(9)
                        color: isActive ? Theme.accent : Theme.avatarBg("cfg:" + modelData)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.length > 0 ? modelData.charAt(0).toUpperCase() : "◆"
                            color: isActive ? Theme.onAccent : Theme.avatarFg("cfg:" + modelData)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(15)
                            font.weight: Font.Bold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            spacing: Theme.s(6)
                            Text {
                                text: modelData
                                color: isActive ? Theme.onAccentContainer : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                visible: isActive
                                Layout.preferredHeight: Theme.s(18)
                                Layout.preferredWidth: activeTag.implicitWidth + Theme.s(10)
                                radius: Theme.s(5)
                                color: Theme.tertiaryContainer
                                Text {
                                    id: activeTag
                                    anchors.centerIn: parent
                                    text: OverlayManager.configAutoSave ? "AUTO SAVE" : "ACTIVE"
                                    color: Theme.onTertiaryContainer
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(9.5)
                                    font.weight: Font.Bold
                                }
                            }
                        }
                        Text {
                            text: isActive
                                  ? "Currently loaded profile"
                                  : "Stored in-game feature and media settings"
                            color: isActive ? Theme.accentMutedText : Theme.subtext0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(11.5)
                        }
                    }

                    MaterialButton {
                        compact: true
                        text: isActive ? "Re-apply" : "Apply"
                        variant: isActive ? "surface" : "tonal"
                        onClicked: OverlayManager.applyConfig(modelData)
                    }
                    MaterialButton {
                        compact: true
                        text: "Delete"
                        variant: "tonal_danger"
                        onClicked: OverlayManager.removeConfig(modelData)
                    }
                }
                HoverHandler { id: profileMouse }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.s(72)
            visible: OverlayManager.configNames.length === 0
            radius: Theme.s(12)
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider
            Text {
                anchors.centerIn: parent
                text: "No profiles yet · save your current in-game GUI settings above"
                color: Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(12.5)
            }
        }
    }
}

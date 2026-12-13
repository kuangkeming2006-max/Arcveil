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
        contentHeight: aboutContent.implicitHeight + Theme.s(40)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: aboutContent
            x: Math.round((parent.width - width) / 2)
            y: Theme.s(18)
            width: Math.min(parent.width - Theme.s(40), 1040)
            spacing: Theme.s(14)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: "About"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(18)
                    font.weight: Font.DemiBold
                }
                Text {
                    objectName: "aboutBuildLabel"
                    text: "Arcveil · Internal build " + MappingService.internalVersion
                    color: Theme.subtext0
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(12)
                }
            }

            // Tonal hero card (radius 14px, 1px subtle border)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: heroRow.implicitHeight + Theme.s(36)
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.accentContainer
                border.width: 1
                border.color: Theme.withAlpha(Theme.accent, Theme.dark ? 0.30 : 0.22)

                RowLayout {
                    id: heroRow
                    anchors.fill: parent
                    anchors.margins: Theme.s(18)
                    spacing: Theme.s(16)

                    Rectangle {
                        Layout.preferredWidth: Theme.s(56)
                        Layout.preferredHeight: Theme.s(56)
                        radius: Theme.s(14)
                        antialiasing: true
                        color: Theme.accent
                        Text {
                            objectName: "aboutBrandGlyph"
                            anchors.centerIn: parent
                            text: "A"
                            color: host.primaryForegroundColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(24)
                            font.weight: Font.Bold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(6)
                        RowLayout {
                            spacing: Theme.s(8)
                            Text {
                                text: "Arcveil"
                                color: Theme.onAccentContainer
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(18)
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                Layout.preferredHeight: Theme.s(20)
                                Layout.preferredWidth: stackTag.implicitWidth + Theme.s(12)
                                radius: Theme.s(5)
                                color: Theme.tertiaryContainer
                                Text {
                                    id: stackTag
                                    anchors.centerIn: parent
                                    text: "M3 × Catppuccin"
                                    color: Theme.onTertiaryContainer
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(10.5)
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "C++20 · Qt 6 / QML · JVMTI / JNI · Dear ImGui · OpenGL 2 & Core 3.2+ · Authenticated bidirectional local IPC"
                            color: Theme.accentMutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(12.5)
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: width >= 660 ? 2 : 1
                columnSpacing: Theme.s(12)
                rowSpacing: Theme.s(12)

                Repeater {
                    model: [
                        { "badge": "QT6", "title": "Controller", "body": "Windows process discovery, DPAPI-protected API storage, asynchronous HTTPS, and Catppuccin × M3 QML desktop workspace." },
                        { "badge": "JNI", "title": "Native Agent", "body": "In-process OpenGL renderer with safe JVM thread attachment, verified pre-injection mapping packs, cached JNI bindings, and reversible hooks." },
                        { "badge": "SEC", "title": "License & privacy", "body": "Apache-2.0 · Third-party notices are included with Arcveil. Hypixel API credentials remain encrypted under the current Windows user profile." },
                        { "badge": "HUD", "title": "In-game GUI & modules", "body": "M3 × Catppuccin Click GUI, ESP, Nametags, Bed Alerts, Aim Assist, FreeLook, Smart Hotbar, Blacklist, and Windows Now Playing." }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: cardInner.implicitHeight + Theme.s(28)
                        radius: Theme.s(12)
                        antialiasing: true
                        color: Theme.mantle
                        border.width: 1
                        border.color: Theme.divider

                        ColumnLayout {
                            id: cardInner
                            anchors.fill: parent
                            anchors.margins: Theme.s(14)
                            spacing: Theme.s(6)

                            RowLayout {
                                spacing: Theme.s(8)
                                Rectangle {
                                    Layout.preferredWidth: Theme.s(30)
                                    Layout.preferredHeight: Theme.s(20)
                                    radius: Theme.s(5)
                                    color: Theme.avatarBg("about:" + modelData.title)
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.badge
                                        color: Theme.avatarFg("about:" + modelData.title)
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: Theme.sp(10)
                                        font.weight: Font.Bold
                                    }
                                }
                                Text {
                                    text: modelData.title
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(14.5)
                                    font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.body
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                lineHeight: 1.4
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

Rectangle {
    id: root

    property color primaryColor: Theme.accent
    property color textColor: Theme.text
    property color secondaryTextColor: Theme.subtext0
    property color surfaceColor: Theme.mantle
    property color outlineColor: Theme.divider

    implicitHeight: cardCol.implicitHeight + Theme.s(32)
    radius: Theme.s(14)
    antialiasing: true
    color: Theme.mantle
    border.width: 1
    border.color: Theme.divider

    ColumnLayout {
        id: cardCol
        anchors.fill: parent
        anchors.margins: Theme.s(16)
        spacing: Theme.s(12)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(10)

            Rectangle {
                Layout.preferredWidth: Theme.s(36)
                Layout.preferredHeight: Theme.s(36)
                radius: Theme.s(9)
                color: Theme.accentContainer
                Text {
                    anchors.centerIn: parent
                    text: "H"
                    color: Theme.onAccentContainer
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(16)
                    font.weight: Font.Bold
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: "Hypixel Bed Wars lookup"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(15)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: "Official API · player-name query · six-hour memory cache"
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(11.5)
                    elide: Text.ElideRight
                }
            }

            BusyIndicator {
                running: HypixelApi.busy
                visible: running
                Layout.preferredWidth: Theme.s(26)
                Layout.preferredHeight: Theme.s(26)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(8)

            MaterialTextField {
                id: playerNameField
                Layout.fillWidth: true
                searchMode: true
                placeholderText: "Minecraft player name"
                enabled: !HypixelApi.busy
                onAccepted: if (text.length > 0) HypixelApi.lookupPlayer(text)
                maximumLength: 16
                Accessible.name: "Minecraft player name"
            }

            MaterialButton {
                text: HypixelApi.busy ? "Loading…" : "Query"
                variant: "filled"
                enabled: !HypixelApi.busy && playerNameField.text.trim().length > 0
                onClicked: HypixelApi.lookupPlayer(playerNameField.text)
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: width >= 620 ? 4 : 2
            columnSpacing: Theme.s(8)
            rowSpacing: Theme.s(8)

            Repeater {
                model: [
                    { "label": "WINS", "value": HypixelApi.wins.toString(), "highlight": false },
                    { "label": "LOSSES", "value": HypixelApi.losses.toString(), "highlight": false },
                    { "label": "W/L RATIO", "value": HypixelApi.winRate.toFixed(2), "highlight": true },
                    { "label": "FKDR", "value": HypixelApi.fkdr.toFixed(2), "highlight": true },
                    { "label": "FINAL KILLS", "value": HypixelApi.finalKills.toString(), "highlight": false },
                    { "label": "FINAL DEATHS", "value": HypixelApi.finalDeaths.toString(), "highlight": false },
                    { "label": "BEDS BROKEN", "value": HypixelApi.bedsBroken.toString(), "highlight": false },
                    { "label": "BEDS LOST", "value": HypixelApi.bedsLost.toString(), "highlight": false }
                ]

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.s(56)
                    radius: Theme.s(10)
                    color: modelData.highlight ? Theme.accentContainer : Theme.base
                    border.width: 1
                    border.color: modelData.highlight
                                  ? Theme.withAlpha(Theme.accent, 0.30)
                                  : Theme.divider

                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.value
                            color: modelData.highlight ? Theme.onAccentContainer : Theme.text
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.sp(15)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: modelData.highlight ? Theme.accentMutedText : Theme.overlay0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(9.5)
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(8)
            Rectangle {
                Layout.preferredWidth: Theme.s(7)
                Layout.preferredHeight: Theme.s(7)
                radius: width / 2
                color: HypixelApi.state === HypixelApi.Ready ? Theme.green
                       : (HypixelApi.state === HypixelApi.Error ? Theme.red : Theme.accent)
            }
            Text {
                Layout.fillWidth: true
                text: HypixelApi.errorMessage.length > 0
                      ? HypixelApi.errorMessage
                      : (!HypixelApi.apiConfigured
                         ? "Add an API key in Settings to enable official queries"
                         : HypixelApi.statusMessage)
                color: HypixelApi.errorMessage.length > 0 ? Theme.red : Theme.subtext0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(11.5)
                elide: Text.ElideRight
            }
            Rectangle {
                visible: HypixelApi.rateRemaining >= 0
                Layout.preferredHeight: Theme.s(20)
                Layout.preferredWidth: rateText.implicitWidth + Theme.s(10)
                radius: Theme.s(5)
                color: Theme.surface0
                Text {
                    id: rateText
                    anchors.centerIn: parent
                    text: "API " + HypixelApi.rateRemaining + "/" + HypixelApi.rateLimit
                    color: Theme.subtext0
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(10)
                    font.weight: Font.Medium
                }
            }
        }
    }
}

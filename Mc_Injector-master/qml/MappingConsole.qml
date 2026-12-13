import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

Popup {
    id: mappingPopup
    objectName: "mappingConsole"
    required property var host
    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: Math.min(host.width - Theme.s(40), Theme.s(1040))
    height: Math.min(host.height - Theme.s(48), Theme.s(720))
    padding: Theme.s(18)
    modal: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    background: Rectangle {
        color: Theme.base
        border.width: 1
        border.color: Theme.divider
        radius: Theme.s(14)
        antialiasing: true
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 190; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 190; easing.type: Easing.OutCubic }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 150; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 1.0; to: 0.96; duration: 150; easing.type: Easing.OutCubic }
        }
    }

    contentItem: ColumnLayout {
        spacing: Theme.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(10)
            Text {
                text: "Mapping Console"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(17)
                font.weight: Font.DemiBold
            }
            Rectangle {
                Layout.preferredHeight: Theme.s(20)
                Layout.preferredWidth: devVerLabel.implicitWidth + Theme.s(12)
                radius: Theme.s(5)
                color: Theme.tertiaryContainer
                Text {
                    id: devVerLabel
                    anchors.centerIn: parent
                    text: "DEV · " + MappingService.internalVersion
                    color: Theme.onTertiaryContainer
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.sp(10)
                    font.weight: Font.Bold
                }
            }
            Item { Layout.fillWidth: true }
            MaterialButton {
                objectName: "mappingConsoleClose"
                compact: true
                variant: "ghost"
                text: "Close"
                onClicked: mappingPopup.close()
            }
        }

        Text {
            Layout.fillWidth: true
            text: MappingService.status || "No mapping check has run in this session."
            textFormat: Text.PlainText
            color: Theme.subtext0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sp(12)
            elide: Text.ElideRight
        }

        ScanIndicator {
            Layout.fillWidth: true
            running: MappingService.busy
            visible: MappingService.busy
            color: Theme.accent
        }

        MaterialTextField {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.s(32)
            readOnly: true
            text: MappingService.fingerprint
            placeholderText: "Runtime fingerprint appears here after capture"
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.sp(11.5)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(8)
            MaterialTextField {
                id: filter
                objectName: "mappingConsoleFilter"
                Layout.fillWidth: true
                searchMode: true
                placeholderText: "Filter symbols, events, or failure reasons"
            }
            MaterialButton {
                compact: true
                variant: "surface"
                text: "Clear view"
                onClicked: MappingService.clearEvents()
            }
            MaterialButton {
                compact: true
                variant: "tonal"
                text: "Rollback previous"
                enabled: !MappingService.busy
                onClicked: MappingService.rollback()
            }
            MaterialButton {
                compact: true
                variant: "tonal_danger"
                text: "Cancel Attach"
                enabled: MappingService.busy
                onClicked: OverlayManager.cancelAttach()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.s(12)
            color: Theme.mantle
            border.width: 1
            border.color: Theme.divider
            clip: true

            ListView {
                id: events
                objectName: "mappingConsoleEvents"
                anchors.fill: parent
                anchors.margins: Theme.s(8)
                clip: true
                spacing: Theme.s(6)
                model: MappingService.events
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: row
                    required property string kind
                    required property string timeText
                    required property string symbol
                    required property string mappingText
                    required property real confidence
                    required property string evidence
                    required property string reason
                    required property string detail
                    required property bool accepted
                    readonly property bool matches: filter.text.length === 0 ||
                        (kind + " " + symbol + " " + mappingText + " " + detail + " " + evidence).toLowerCase().includes(filter.text.toLowerCase())
                    width: events.width - Theme.s(10)
                    height: matches ? rowContent.implicitHeight + Theme.s(16) : 0
                    visible: matches
                    radius: Theme.s(9)
                    color: Theme.base
                    border.width: 1
                    border.color: Theme.divider

                    ColumnLayout {
                        id: rowContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.s(8)
                        spacing: Theme.s(3)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.s(8)
                            Text {
                                text: row.timeText
                                color: Theme.overlay0
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.sp(11)
                            }
                            Rectangle {
                                Layout.preferredHeight: Theme.s(18)
                                Layout.preferredWidth: kindText.implicitWidth + Theme.s(10)
                                radius: Theme.s(4)
                                color: Theme.accentContainer
                                Text {
                                    id: kindText
                                    anchors.centerIn: parent
                                    text: row.kind
                                    color: Theme.onAccentContainer
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(10.5)
                                    font.weight: Font.Bold
                                    textFormat: Text.PlainText
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: row.symbol
                                color: Theme.text
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                            Rectangle {
                                visible: row.confidence >= 0
                                Layout.preferredHeight: Theme.s(18)
                                Layout.preferredWidth: confText.implicitWidth + Theme.s(10)
                                radius: Theme.s(4)
                                color: row.accepted ? Theme.greenContainer : Theme.redContainer
                                Text {
                                    id: confText
                                    anchors.centerIn: parent
                                    text: Math.round(row.confidence * 100) + "%"
                                    color: row.accepted ? Theme.onGreenContainer : Theme.onRedContainer
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(10.5)
                                    font.weight: Font.Bold
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: row.kind === "symbol" ? (row.mappingText || row.reason) : row.detail
                            color: Theme.text
                            textFormat: Text.PlainText
                            wrapMode: Text.WrapAnywhere
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(12)
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: row.evidence
                            color: Theme.subtext0
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(11)
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: events.count === 0
                    text: "Checks run automatically before injection.\nThis console stays hidden unless you open it."
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.subtext0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12.5)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.s(10)
            Text {
                text: "Rollback applies to the next injection. The active Agent registry stays frozen."
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(11)
            }
            Item { Layout.fillWidth: true }
        }

        MaterialTextField {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.s(30)
            readOnly: true
            text: MappingService.logPath
            placeholderText: "JSONL log path"
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.sp(11)
        }
    }
}

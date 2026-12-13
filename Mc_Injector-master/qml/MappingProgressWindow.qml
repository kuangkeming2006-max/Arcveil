import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import McOverlay 1.0

ApplicationWindow {
    id: window
    objectName: "mappingProgressWindow"
    required property var host
    title: "Arcveil · Mapping / 反混淆进度"
    width: 1120
    height: 760
    minimumWidth: 900
    minimumHeight: 640
    visible: false
    color: Theme.crust

    onVisibleChanged: if (visible) Theme.syncWindowChrome(window)
    onClosing: function(close) { close.accepted = true } // Closing hides only; controller lives in C++.

    Connections {
        target: Theme
        function onThemeChanged() { if (window.visible) Theme.syncWindowChrome(window) }
    }
    Connections {
        target: MappingProgress
        function onOpenRequested() {
            window.show()
            Theme.syncWindowChrome(window)
            window.raise()
            window.requestActivate()
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 8
        radius: Theme.s(14)
        antialiasing: true
        color: Theme.base
        border.width: 1
        border.color: Theme.divider
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.s(18)
            spacing: Theme.s(12)

            // Header
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    spacing: 2
                    Text {
                        text: "Mapping / 反混淆进度"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(18)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "运行时映射管线 · 每一个解析结果均保留来源与置信度"
                        color: Theme.subtext0
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(12)
                    }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    Layout.preferredHeight: Theme.s(22)
                    Layout.preferredWidth: verTxt.implicitWidth + Theme.s(14)
                    radius: Theme.s(6)
                    color: Theme.tertiaryContainer
                    Text {
                        id: verTxt
                        anchors.centerIn: parent
                        text: "ARCVEIL / " + MappingService.internalVersion
                        color: Theme.onTertiaryContainer
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.sp(10.5)
                        font.weight: Font.Bold
                    }
                }
            }

            // 4-step pipeline strip
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.s(10)
                Repeater {
                    model: ["查询本地 Cache", "获取 Snapshot", "自动反混淆", "反混淆成功"]
                    delegate: Rectangle {
                        id: stage
                        required property int index
                        required property string modelData
                        readonly property string stateName: MappingProgress.steps[index] || "pending"
                        Layout.fillWidth: true
                        implicitHeight: Theme.s(64)
                        radius: Theme.s(12)
                        antialiasing: true
                        color: stateName === "success" ? Theme.greenContainer
                               : (stateName === "failed" ? Theme.redContainer
                                  : (stateName === "running" ? Theme.accentContainer : Theme.mantle))
                        border.width: 1
                        border.color: stateName === "failed" ? Theme.red
                                      : (stateName === "success" ? Theme.green
                                         : (stateName === "running" ? Theme.accent : Theme.divider))
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.s(10)
                            spacing: Theme.s(4)
                            RowLayout {
                                Text {
                                    text: (stage.index + 1).toString().padStart(2, "0")
                                    color: Theme.overlay0
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(10.5)
                                    font.weight: Font.Bold
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: stage.stateName.toUpperCase()
                                    color: stage.stateName === "degraded" ? Theme.yellow
                                           : (stage.stateName === "success" ? Theme.onGreenContainer
                                              : (stage.stateName === "failed" ? Theme.onRedContainer
                                                 : (stage.stateName === "running" ? Theme.onAccentContainer : Theme.overlay0)))
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(10)
                                    font.weight: Font.Bold
                                    SequentialAnimation on opacity {
                                        running: window.visible && stage.stateName === "running"
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 0.4; duration: 600 }
                                        NumberAnimation { to: 1.0; duration: 600 }
                                    }
                                }
                            }
                            Text {
                                text: stage.modelData
                                color: stage.stateName === "success" ? Theme.onGreenContainer
                                       : (stage.stateName === "failed" ? Theme.onRedContainer : Theme.text)
                                font.family: Theme.fontFamily
                                font.weight: Font.DemiBold
                                font.pixelSize: Theme.sp(13)
                            }
                        }

                        Rectangle {
                            visible: stage.stateName === "running"
                            anchors.bottom: parent.bottom
                            height: 2
                            width: parent.width / 3
                            color: Theme.accent
                            SequentialAnimation on x {
                                running: window.visible && stage.stateName === "running"
                                loops: Animation.Infinite
                                NumberAnimation { from: 0; to: stage.width * 2 / 3; duration: 900; easing.type: Easing.InOutCubic }
                                NumberAnimation { to: 0; duration: 900; easing.type: Easing.InOutCubic }
                            }
                        }
                    }
                }
            }

            // Reference card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: refCol.implicitHeight + Theme.s(22)
                color: Theme.mantle
                radius: Theme.s(12)
                border.width: 1
                border.color: Theme.divider

                ColumnLayout {
                    id: refCol
                    anchors.fill: parent
                    anchors.margins: Theme.s(12)
                    spacing: Theme.s(6)

                    RowLayout {
                        Text {
                            text: "REFERENCE"
                            color: Theme.overlay0
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(10.5)
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredHeight: Theme.s(20)
                            Layout.preferredWidth: refBadgeTxt.implicitWidth + Theme.s(12)
                            radius: Theme.s(5)
                            color: MappingProgress.reference.referenceAvailable ? Theme.greenContainer : Theme.yellowContainer
                            Text {
                                id: refBadgeTxt
                                objectName: "mappingReferenceStatus"
                                anchors.centerIn: parent
                                text: MappingProgress.reference.referenceAvailable ? "Verified reference selected" : "No reference selected"
                                color: MappingProgress.reference.referenceAvailable ? Theme.onGreenContainer : Theme.onYellowContainer
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(10.5)
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: Theme.s(12)
                        rowSpacing: 2
                        Repeater {
                            model: ["referenceAvailable", "sourceClientFamily", "sourceFingerprint", "sourcePack / sourceSnapshot", "targetClientFamily", "targetFingerprint", "selectionReason"]
                            delegate: RowLayout {
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.columnSpan: 2
                                spacing: Theme.s(12)
                                Text {
                                    text: modelData
                                    Layout.preferredWidth: Theme.s(186)
                                    color: Theme.subtext0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(11)
                                }
                                TextInput {
                                    Layout.fillWidth: true
                                    readOnly: true
                                    selectByMouse: true
                                    clip: true
                                    text: modelData === "sourcePack / sourceSnapshot"
                                          ? ((MappingProgress.reference.sourcePack || "—") + " / " + (MappingProgress.reference.sourceSnapshot || "—"))
                                          : String(MappingProgress.reference[modelData] ?? "—")
                                    color: Theme.text
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.sp(11)
                                }
                            }
                        }
                    }
                }
            }

            // Three status buckets
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.s(10)
                Repeater {
                    model: [
                        { title: "进行中", category: "active" },
                        { title: "已完成", category: "completed" },
                        { title: "待匹配", category: "pending" }
                    ]
                    delegate: Rectangle {
                        id: bucket
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Theme.mantle
                        radius: Theme.s(12)
                        border.width: 1
                        border.color: Theme.divider
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.s(12)
                            spacing: Theme.s(10)

                            RowLayout {
                                Text {
                                    text: bucket.modelData.title
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.weight: Font.DemiBold
                                    font.pixelSize: Theme.sp(14)
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    Layout.preferredHeight: Theme.s(20)
                                    Layout.preferredWidth: Math.max(Theme.s(24), countTxt.implicitWidth + Theme.s(10))
                                    radius: Theme.s(5)
                                    color: bucket.modelData.category === "completed"
                                           ? Theme.greenContainer
                                           : (bucket.modelData.category === "active" ? Theme.accentContainer : Theme.surface0)
                                    Text {
                                        id: countTxt
                                        anchors.centerIn: parent
                                        text: MappingProgress[bucket.modelData.category + "Count"]
                                        color: bucket.modelData.category === "completed"
                                               ? Theme.onGreenContainer
                                               : (bucket.modelData.category === "active" ? Theme.onAccentContainer : Theme.subtext0)
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: Theme.sp(11.5)
                                        font.weight: Font.Bold
                                    }
                                }
                            }

                            ListView {
                                id: list
                                objectName: "mapping_" + bucket.modelData.category
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: Theme.s(6)
                                model: MappingProgress[bucket.modelData.category]
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                                add: Transition {
                                    ParallelAnimation {
                                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                                        NumberAnimation { property: "x"; from: -12; to: 0; duration: 200; easing.type: Easing.OutCubic }
                                    }
                                }
                                remove: Transition {
                                    ParallelAnimation {
                                        NumberAnimation { property: "opacity"; to: 0; duration: 180; easing.type: Easing.OutCubic }
                                        NumberAnimation { property: "x"; to: 14; duration: 180; easing.type: Easing.OutCubic }
                                    }
                                }
                                displaced: Transition {
                                    NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
                                }

                                delegate: Rectangle {
                                    id: symbolRow
                                    required property string symbol
                                    required property string logicalName
                                    required property string runtimeName
                                    required property string symbolStatus
                                    required property real confidence
                                    required property string evidence
                                    required property string reason
                                    required property bool settling
                                    required property bool isRequired
                                    required property bool isVerified
                                    width: list.width
                                    height: content.implicitHeight + Theme.s(18)
                                    radius: Theme.s(9)
                                    color: Theme.base
                                    border.width: 1
                                    border.color: settling ? Theme.green : Theme.divider
                                    clip: true

                                    HoverHandler { id: rowHover }
                                    ToolTip.visible: rowHover.hovered
                                    ToolTip.delay: 450
                                    ToolTip.text: symbolRow.symbol + "\n" + (symbolRow.reason || symbolRow.evidence)

                                    Rectangle {
                                        visible: symbolRow.symbolStatus === "active" && !symbolRow.settling
                                        anchors.bottom: parent.bottom
                                        height: 2
                                        width: parent.width / 4
                                        color: Theme.accent
                                        SequentialAnimation on x {
                                            running: window.visible && MappingProgress.matchingEnabled && symbolRow.symbolStatus === "active" && !symbolRow.settling
                                            loops: Animation.Infinite
                                            NumberAnimation { from: 0; to: symbolRow.width * 3 / 4; duration: 1000; easing.type: Easing.InOutCubic }
                                            NumberAnimation { to: 0; duration: 1000; easing.type: Easing.InOutCubic }
                                        }
                                    }

                                    ColumnLayout {
                                        id: content
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: Theme.s(9)
                                        spacing: Theme.s(3)

                                        Text {
                                            Layout.fillWidth: true
                                            text: symbolRow.logicalName
                                            textFormat: Text.PlainText
                                            color: Theme.text
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.sp(12)
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: "→  " + (symbolRow.runtimeName || "等待运行时证据")
                                            textFormat: Text.PlainText
                                            elide: Text.ElideMiddle
                                            color: symbolRow.settling || symbolRow.symbolStatus === "completed" ? Theme.green : Theme.subtext0
                                            font.family: Theme.monoFontFamily
                                            font.pixelSize: Theme.sp(11.5)
                                            SequentialAnimation on opacity {
                                                running: window.visible && MappingProgress.matchingEnabled && symbolRow.symbolStatus === "active" && !symbolRow.settling
                                                loops: Animation.Infinite
                                                NumberAnimation { to: 0.35; duration: 500 }
                                                NumberAnimation { to: 1.0; duration: 500 }
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            font.family: Theme.monoFontFamily
                                            font.pixelSize: Theme.sp(10)
                                            color: Theme.overlay0
                                            text: (symbolRow.isRequired ? "required" : "optional") + " · conf " + symbolRow.confidence.toFixed(2)
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            wrapMode: Text.Wrap
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.sp(10.5)
                                            font.weight: Font.Medium
                                            color: symbolRow.isVerified ? Theme.green : (symbolRow.runtimeName ? Theme.yellow : Theme.overlay0)
                                            text: symbolRow.isVerified ? "verified" : (symbolRow.runtimeName ? "provisional / awaiting-final-validation" : "unresolved")
                                        }
                                        Text {
                                            visible: text.length > 0
                                            Layout.fillWidth: true
                                            wrapMode: Text.Wrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            text: symbolRow.reason || symbolRow.evidence
                                            textFormat: Text.PlainText
                                            color: Theme.subtext0
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.sp(10.5)
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: list.count === 0
                                    text: "暂无项目"
                                    color: Theme.overlay0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                }
                            }
                        }
                    }
                }
            }

            // Footer action bar
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.s(8)
                Text {
                    Layout.fillWidth: true
                    text: MappingProgress.status
                    textFormat: Text.PlainText
                    color: Theme.subtext0
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sp(12)
                }
                MaterialButton {
                    objectName: "mappingStopMatching"
                    compact: true
                    variant: "tonal"
                    text: "Pause Automatic Matching"
                    enabled: MappingProgress.matchingEnabled
                    onClicked: MappingProgress.stopMatching()
                }
                MaterialButton {
                    compact: true
                    variant: "filled"
                    text: "Resume Automatic Matching"
                    visible: !MappingProgress.matchingEnabled && !MappingProgress.successful
                    enabled: MappingService.busy
                    onClicked: MappingProgress.resumeMatching()
                }
                MaterialButton {
                    compact: true
                    variant: "surface"
                    text: "关闭窗口"
                    onClicked: window.close()
                }
            }

            Text {
                text: "关闭窗口不会停止后台任务。停止匹配会暂停后续 snapshot watch / retry，也不会分离 Agent。"
                color: Theme.overlay0
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sp(11)
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import McOverlay 1.0

// Section 3.3C: Settings page with grouped cards (16px padding, 12px spacing),
// horizontal M3Switch rows, 4 Catppuccin flavors, 8 preset accents + Material You
// custom seed hex, 4-tier UI scale, and 3 canvas micro-textures.
Item {
    required property var host
    signal autoRefreshRequested(bool enabled)
    signal mappingConsoleRequested()

    id: settingsPage

    readonly property var flavorIds: ["latte", "warm", "frappe", "mocha"]
    readonly property var flavorLabels: ["Latte", "Warm", "Frappé", "Mocha"]
    readonly property var scaleValues: [0.90, 1.00, 1.15, 1.30]
    readonly property var scaleLabels: ["90%", "100%", "115%", "130%"]
    readonly property var textureIds: ["solid", "dots", "ambient"]
    readonly property var textureLabels: ["Solid", "Dots", "Ambient"]

    function indexForScale(val) {
        let best = 1
        let bestDiff = 99
        for (let i = 0; i < scaleValues.length; ++i) {
            const d = Math.abs(scaleValues[i] - val)
            if (d < bestDiff) { bestDiff = d; best = i }
        }
        return best
    }

    WheelPage {
        anchors.fill: parent
        contentWidth: width
        contentHeight: settingsContent.implicitHeight + Theme.s(40)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
            id: settingsContent
            x: Math.round((parent.width - width) / 2)
            y: Theme.s(18)
            width: Math.min(parent.width - Theme.s(40), 1080)
            spacing: Theme.s(12)

            // Header + always-visible developer actions (openMappingConsoleButton stays above fold)
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.s(12)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Settings"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(18)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Appearance, M3 × Catppuccin theming, scaling, and JVM runtime options"
                        color: Theme.subtext0
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(12.5)
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                MaterialButton {
                    objectName: "openMappingProgressButton"
                    text: "Mapping Progress"
                    variant: "surface"
                    toolTip: "Open Mapping / 反混淆进度 (Ctrl+Shift+P)"
                    onClicked: MappingProgress.open()
                }
                MaterialButton {
                    objectName: "openMappingConsoleButton"
                    text: "Mapping Console"
                    variant: "tonal"
                    toolTip: "Open Mapping Console (Ctrl+Shift+M)"
                    onClicked: settingsPage.mappingConsoleRequested()
                }
            }

            // Card 1: Appearance & Theme Studio (M3 x Catppuccin)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: appearanceCol.implicitHeight + Theme.s(32)
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.mantle
                border.width: 1
                border.color: Theme.divider

                ColumnLayout {
                    id: appearanceCol
                    anchors.fill: parent
                    anchors.margins: Theme.s(16)
                    spacing: Theme.s(14)

                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Appearance & theme"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(15)
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Catppuccin surface flavors, Material You seed color, global scale, and canvas texture"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }
                        }
                        // Live primary + derived tertiary preview pills
                        Row {
                            spacing: Theme.s(6)
                            Rectangle {
                                width: Theme.s(22); height: Theme.s(22); radius: Theme.s(6)
                                color: Theme.accent
                                border.width: 1; border.color: Theme.divider
                                ToolTip.visible: primHover.hovered
                                ToolTip.text: "Primary accent"
                                HoverHandler { id: primHover }
                            }
                            Rectangle {
                                width: Theme.s(22); height: Theme.s(22); radius: Theme.s(6)
                                color: Theme.tertiary
                                border.width: 1; border.color: Theme.divider
                                ToolTip.visible: tertHover.hovered
                                ToolTip.text: "Derived tertiary (+45°)"
                                HoverHandler { id: tertHover }
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                    // Row A: 4 Base Themes (Latte / Warm / Frappe / Mocha)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "Base theme"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Four-tier surface luminance ladder synced with native Windows titlebar"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        M3SegmentedControl {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredWidth: Theme.s(304)
                            model: settingsPage.flavorLabels
                            currentIndex: Math.max(0, settingsPage.flavorIds.indexOf(Theme.flavor))
                            onActivated: function(idx) {
                                host.applyThemeTransition(function() {
                                    AppSettings.themeFlavor = settingsPage.flavorIds[idx]
                                })
                            }
                        }
                    }

                    // Row B: 8 Balanced Preset Accents + Material You Custom Seed Color
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(8)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.s(12)
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: "Accent & Material You seed"
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(13.5)
                                    font.weight: Font.Medium
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: "Choose a balanced preset or enter any Hex seed to generate primary + tertiary tonal containers"
                                    color: Theme.subtext0
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(12)
                                    elide: Text.ElideRight
                                }
                            }

                            // Preset swatches
                            Row {
                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                spacing: Theme.s(6)
                                Repeater {
                                    model: Theme.accentPresets
                                    delegate: Item {
                                        required property var modelData
                                        readonly property bool active: Theme.accentPreset === modelData.id
                                        width: Theme.s(28)
                                        height: Theme.s(28)

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: active ? Theme.s(26) : (swatchMouse.containsMouse ? Theme.s(24) : Theme.s(22))
                                            height: width
                                            radius: width / 2
                                            antialiasing: true
                                            color: modelData.color
                                            border.width: active ? 2 : 1
                                            border.color: active ? Theme.text : Theme.withAlpha(Theme.divider, 0.7)

                                            Behavior on width { NumberAnimation { duration: 155; easing.type: Easing.OutCubic } }

                                            Text {
                                                anchors.centerIn: parent
                                                visible: active
                                                text: "✓"
                                                color: Theme.onAccent
                                                font.pixelSize: Theme.sp(12)
                                                font.weight: Font.Bold
                                            }
                                        }

                                        MouseArea {
                                            id: swatchMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: host.applyThemeTransition(function() {
                                                AppSettings.accentPreset = modelData.id
                                            })
                                        }
                                        ToolTip.visible: swatchMouse.containsMouse
                                        ToolTip.delay: 350
                                        ToolTip.text: modelData.label
                                    }
                                }
                            }
                        }

                        // Custom Seed Hex bar
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.s(8)
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "Custom seed"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                            }
                            MaterialTextField {
                                id: seedHexInput
                                Layout.preferredWidth: Theme.s(116)
                                Layout.preferredHeight: Theme.s(30)
                                text: AppSettings.customSeedColor
                                placeholderText: "#8839ef"
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.sp(12)
                                maximumLength: 7
                                onAccepted: {
                                    if (Theme.isValidHex(text)) {
                                        host.applyThemeTransition(function() {
                                            AppSettings.customSeedColor = seedHexInput.text
                                        })
                                    }
                                }
                            }
                            MaterialButton {
                                compact: true
                                variant: Theme.accentPreset === "custom" ? "filled" : "tonal"
                                text: "Apply seed"
                                enabled: Theme.isValidHex(seedHexInput.text)
                                onClicked: host.applyThemeTransition(function() {
                                    AppSettings.customSeedColor = seedHexInput.text
                                })
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                    // Row C: 4-tier Global UI Scale (90% / 100% / 115% / 130%)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "Interface scale"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Compact 90% · Standard 100% · Comfortable 115% · Large 130%"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        M3SegmentedControl {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredWidth: Theme.s(268)
                            model: settingsPage.scaleLabels
                            currentIndex: settingsPage.indexForScale(Theme.uiScale)
                            onActivated: function(idx) {
                                AppSettings.uiScale = settingsPage.scaleValues[idx]
                            }
                        }
                    }

                    // Row D: Canvas Micro-Texture (Solid / Dots / Ambient)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "Canvas backdrop texture"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Pure base surface, subtle 22px vector dot matrix, or dual accent/tertiary corner glow"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        M3SegmentedControl {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredWidth: Theme.s(236)
                            model: settingsPage.textureLabels
                            currentIndex: Math.max(0, settingsPage.textureIds.indexOf(Theme.canvasTexture))
                            onActivated: function(idx) {
                                AppSettings.canvasTexture = settingsPage.textureIds[idx]
                            }
                        }
                    }
                }
            }

            // Card 2: Discovery & In-Game Controls (M3Switch horizontal rows)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: runtimeCol.implicitHeight + Theme.s(32)
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.mantle
                border.width: 1
                border.color: Theme.divider

                ColumnLayout {
                    id: runtimeCol
                    anchors.fill: parent
                    anchors.margins: Theme.s(16)
                    spacing: Theme.s(12)

                    Text {
                        text: "Discovery & in-game overlay"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sp(15)
                        font.weight: Font.DemiBold
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                    // Automatic process refresh (M3Switch)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "Automatic process refresh"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Rescan running Java processes every five seconds"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        M3Switch {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            checked: host.autoRefresh
                            onToggled: settingsPage.autoRefreshRequested(checked)
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                    // Click GUI Hotkey
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "Click GUI hotkey"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Only this configurable key opens the in-game menu"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        KeyCaptureButton {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredWidth: Theme.s(168)
                            virtualKey: OverlayManager.menuHotkey
                            onKeyCaptured: function(key) { OverlayManager.menuHotkey = key }
                            Accessible.name: "Click GUI hotkey"
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

                    // In-game interface size
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(14)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: "In-game interface size"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(13.5)
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                text: "Four display scale presets synchronized with Click GUI"
                                color: Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                                elide: Text.ElideRight
                            }
                        }
                        M3SegmentedControl {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.preferredWidth: Theme.s(220)
                            model: ["S", "M", "L", "XL"]
                            currentIndex: OverlayManager.guiScaleIndex
                            onActivated: function(idx) { OverlayManager.guiScaleIndex = idx }
                        }
                    }
                }
            }

            // Card 3: Hypixel API Key (DPAPI protected, built-in show/hide eye toggle)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: apiKeyCol.implicitHeight + Theme.s(32)
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.mantle
                border.width: 1
                border.color: Theme.divider

                ColumnLayout {
                    id: apiKeyCol
                    anchors.fill: parent
                    anchors.margins: Theme.s(16)
                    spacing: Theme.s(10)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(10)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RowLayout {
                                spacing: Theme.s(8)
                                Text {
                                    text: "Hypixel API key"
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.sp(15)
                                    font.weight: Font.DemiBold
                                }
                                Rectangle {
                                    Layout.preferredHeight: Theme.s(20)
                                    Layout.preferredWidth: keyStatusBadge.implicitWidth + Theme.s(12)
                                    radius: Theme.s(5)
                                    color: ApiKeys.configured ? Theme.greenContainer : Theme.surface0
                                    Text {
                                        id: keyStatusBadge
                                        anchors.centerIn: parent
                                        text: ApiKeys.configured ? "ENCRYPTED" : "NOT SET"
                                        color: ApiKeys.configured ? Theme.onGreenContainer : Theme.subtext0
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.sp(10)
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                            Text {
                                text: ApiKeys.statusMessage
                                color: ApiKeys.configured ? Theme.green : Theme.subtext0
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sp(12)
                            }
                        }
                        MaterialButton {
                            compact: true
                            variant: "tonal_danger"
                            text: "Remove"
                            visible: ApiKeys.configured
                            onClicked: ApiKeys.clearKey()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(8)
                        MaterialTextField {
                            id: apiKeyField
                            Layout.fillWidth: true
                            placeholderText: "Paste complete Hypixel Personal / Development API key"
                            passwordToggle: true
                            maximumLength: 8192
                            Accessible.name: "Hypixel API key"
                            onAccepted: if (ApiKeys.saveKey(text)) text = ""
                        }
                        MaterialButton {
                            text: "Save securely"
                            variant: "filled"
                            enabled: apiKeyField.text.trim().length > 0
                            onClicked: if (ApiKeys.saveKey(apiKeyField.text)) apiKeyField.text = ""
                        }
                    }
                }
            }

            // Card 4: Runtime architecture summary (tonal accent + tertiary badges)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: runtimeInfoRow.implicitHeight + Theme.s(28)
                radius: Theme.s(14)
                antialiasing: true
                color: Theme.accentContainer
                border.width: 1
                border.color: Theme.withAlpha(Theme.accent, Theme.dark ? 0.30 : 0.22)

                RowLayout {
                    id: runtimeInfoRow
                    anchors.fill: parent
                    anchors.margins: Theme.s(14)
                    spacing: Theme.s(14)

                    Rectangle {
                        Layout.preferredWidth: Theme.s(40)
                        Layout.preferredHeight: Theme.s(40)
                        radius: Theme.s(10)
                        color: Theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: "GL"
                            color: Theme.onAccent
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.sp(13)
                            font.weight: Font.Bold
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.s(3)
                        Text {
                            text: "Native overlay runtime & verified bindings"
                            color: Theme.onAccentContainer
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(14)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: "JVM Attach + native loader fallback · Dear ImGui · OpenGL 2 & Core 3.2+ · Authenticated IPC · Versioned mapping packs validated prior to injection without installing target-side Mod JARs."
                            color: Theme.accentMutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sp(12)
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}

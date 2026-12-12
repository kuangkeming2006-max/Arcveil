import QtQuick
import McOverlay 1.0

// Section 2.3 optional main canvas micro-texture: solid | dots | ambient.
// Rendered vector-crisp inside the parent's clipped rounded workspace.
Item {
    id: root
    property string mode: Theme.canvasTexture
    clip: true

    Canvas {
        id: textureCanvas
        anchors.fill: parent
        visible: root.mode !== "solid"
        antialiasing: true

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            if (root.mode === "dots") {
                const step = Math.max(16, Math.round(22 * Theme.uiScale))
                const radius = Math.max(0.85, 1.0 * Theme.uiScale)
                const c = Theme.overlay0
                const alpha = Theme.dark ? 0.13 : 0.11
                ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, alpha).toString()
                for (let y = step * 0.5; y < height; y += step) {
                    for (let x = step * 0.5; x < width; x += step) {
                        ctx.beginPath()
                        ctx.arc(x, y, radius, 0, Math.PI * 2)
                        ctx.fill()
                    }
                }
            } else if (root.mode === "ambient") {
                const maxDim = Math.max(width, height)
                const r1 = maxDim * 0.58
                const g1 = ctx.createRadialGradient(width * 0.92, height * 0.06, 0,
                                                    width * 0.92, height * 0.06, r1)
                const a1 = Theme.dark ? 0.07 : 0.06
                g1.addColorStop(0.0, Theme.withAlpha(Theme.accent, a1).toString())
                g1.addColorStop(1.0, Theme.withAlpha(Theme.accent, 0.0).toString())
                ctx.fillStyle = g1
                ctx.fillRect(0, 0, width, height)

                const r2 = maxDim * 0.54
                const g2 = ctx.createRadialGradient(width * 0.08, height * 0.94, 0,
                                                    width * 0.08, height * 0.94, r2)
                const a2 = Theme.dark ? 0.07 : 0.055
                g2.addColorStop(0.0, Theme.withAlpha(Theme.tertiary, a2).toString())
                g2.addColorStop(1.0, Theme.withAlpha(Theme.tertiary, 0.0).toString())
                ctx.fillStyle = g2
                ctx.fillRect(0, 0, width, height)
            }
        }

        Connections {
            target: Theme
            function onThemeChanged() { textureCanvas.requestPaint() }
        }
    }

    onModeChanged: textureCanvas.requestPaint()
}

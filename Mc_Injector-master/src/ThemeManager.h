#pragma once

#include "AppSettings.h"

#include <QColor>
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QWindow>

// Global M3 x Catppuccin design token provider for the Arcveil Injector UI.
// Implements the 4 Catppuccin base flavors (Latte / Warm / Frappe / Mocha),
// 8 balanced preset accents + Material You custom seed color derivation,
// +45 deg HSL tertiary accent derivation, 4-step UI scaling, deterministic
// SHA-256 avatar colors, and native Windows DWM titlebar synchronization.
class ThemeManager final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool dark READ dark NOTIFY themeChanged)
    Q_PROPERTY(QString flavor READ flavor NOTIFY themeChanged)
    Q_PROPERTY(QString accentPreset READ accentPreset NOTIFY themeChanged)
    Q_PROPERTY(QString customSeedColor READ customSeedColor NOTIFY themeChanged)
    Q_PROPERTY(QString canvasTexture READ canvasTexture NOTIFY themeChanged)
    Q_PROPERTY(double uiScale READ uiScale NOTIFY themeChanged)
    Q_PROPERTY(bool smokeTestMode READ smokeTestMode CONSTANT)
    Q_PROPERTY(QString fontFamily READ fontFamily CONSTANT)
    Q_PROPERTY(QString monoFontFamily READ monoFontFamily CONSTANT)

    // 4-tier Catppuccin spatial luminance ladder
    Q_PROPERTY(QColor crust READ crust NOTIFY themeChanged)
    Q_PROPERTY(QColor mantle READ mantle NOTIFY themeChanged)
    Q_PROPERTY(QColor base READ base NOTIFY themeChanged)
    Q_PROPERTY(QColor surface0 READ surface0 NOTIFY themeChanged)
    Q_PROPERTY(QColor surface1 READ surface1 NOTIFY themeChanged)
    Q_PROPERTY(QColor surface2 READ surface2 NOTIFY themeChanged)
    Q_PROPERTY(QColor inputBg READ inputBg NOTIFY themeChanged)
    Q_PROPERTY(QColor inputFocus READ inputFocus NOTIFY themeChanged)
    Q_PROPERTY(QColor divider READ divider NOTIFY themeChanged)
    Q_PROPERTY(QColor text READ text NOTIFY themeChanged)
    Q_PROPERTY(QColor subtext1 READ subtext1 NOTIFY themeChanged)
    Q_PROPERTY(QColor subtext0 READ subtext0 NOTIFY themeChanged)
    Q_PROPERTY(QColor overlay0 READ overlay0 NOTIFY themeChanged)

    // Material 3 Primary Tonal Tokens
    Q_PROPERTY(QColor accent READ accent NOTIFY themeChanged)
    Q_PROPERTY(QColor onAccent READ onAccent NOTIFY themeChanged)
    Q_PROPERTY(QColor accentContainer READ accentContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor onAccentContainer READ onAccentContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor accentMutedText READ accentMutedText NOTIFY themeChanged)

    // Material 3 Derived Tertiary (+45 deg HSL) Tokens
    Q_PROPERTY(QColor tertiary READ tertiary NOTIFY themeChanged)
    Q_PROPERTY(QColor onTertiary READ onTertiary NOTIFY themeChanged)
    Q_PROPERTY(QColor tertiaryContainer READ tertiaryContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor onTertiaryContainer READ onTertiaryContainer NOTIFY themeChanged)

    // Semantic Status Containers
    Q_PROPERTY(QColor green READ green NOTIFY themeChanged)
    Q_PROPERTY(QColor greenContainer READ greenContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor onGreenContainer READ onGreenContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor yellow READ yellow NOTIFY themeChanged)
    Q_PROPERTY(QColor yellowContainer READ yellowContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor onYellowContainer READ onYellowContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor red READ red NOTIFY themeChanged)
    Q_PROPERTY(QColor redContainer READ redContainer NOTIFY themeChanged)
    Q_PROPERTY(QColor onRedContainer READ onRedContainer NOTIFY themeChanged)

    // State Layer Tokens
    Q_PROPERTY(QColor hoverOverlay READ hoverOverlay NOTIFY themeChanged)
    Q_PROPERTY(QColor pressOverlay READ pressOverlay NOTIFY themeChanged)
    Q_PROPERTY(QColor scrim READ scrim NOTIFY themeChanged)

    Q_PROPERTY(QVariantList accentPresets READ accentPresets NOTIFY themeChanged)

public:
    explicit ThemeManager(AppSettings *settings, bool smokeTestMode = false,
                          QObject *parent = nullptr);

    [[nodiscard]] bool dark() const noexcept { return m_dark; }
    [[nodiscard]] QString flavor() const noexcept { return m_flavor; }
    [[nodiscard]] QString accentPreset() const noexcept { return m_accentPreset; }
    [[nodiscard]] QString customSeedColor() const noexcept { return m_customSeedColor; }
    [[nodiscard]] QString canvasTexture() const noexcept { return m_canvasTexture; }
    [[nodiscard]] double uiScale() const noexcept { return m_uiScale; }
    [[nodiscard]] bool smokeTestMode() const noexcept { return m_smokeTestMode; }
    [[nodiscard]] QString fontFamily() const { return QStringLiteral("Segoe UI"); }
    [[nodiscard]] QString monoFontFamily() const { return QStringLiteral("Consolas"); }

    [[nodiscard]] QColor crust() const noexcept { return m_crust; }
    [[nodiscard]] QColor mantle() const noexcept { return m_mantle; }
    [[nodiscard]] QColor base() const noexcept { return m_base; }
    [[nodiscard]] QColor surface0() const noexcept { return m_surface0; }
    [[nodiscard]] QColor surface1() const noexcept { return m_surface1; }
    [[nodiscard]] QColor surface2() const noexcept { return m_surface2; }
    [[nodiscard]] QColor inputBg() const noexcept { return m_inputBg; }
    [[nodiscard]] QColor inputFocus() const noexcept { return m_inputFocus; }
    [[nodiscard]] QColor divider() const noexcept { return m_divider; }
    [[nodiscard]] QColor text() const noexcept { return m_text; }
    [[nodiscard]] QColor subtext1() const noexcept { return m_subtext1; }
    [[nodiscard]] QColor subtext0() const noexcept { return m_subtext0; }
    [[nodiscard]] QColor overlay0() const noexcept { return m_overlay0; }

    [[nodiscard]] QColor accent() const noexcept { return m_accent; }
    [[nodiscard]] QColor onAccent() const noexcept { return m_onAccent; }
    [[nodiscard]] QColor accentContainer() const noexcept { return m_accentContainer; }
    [[nodiscard]] QColor onAccentContainer() const noexcept { return m_onAccentContainer; }
    [[nodiscard]] QColor accentMutedText() const noexcept { return m_accentMutedText; }

    [[nodiscard]] QColor tertiary() const noexcept { return m_tertiary; }
    [[nodiscard]] QColor onTertiary() const noexcept { return m_onTertiary; }
    [[nodiscard]] QColor tertiaryContainer() const noexcept { return m_tertiaryContainer; }
    [[nodiscard]] QColor onTertiaryContainer() const noexcept { return m_onTertiaryContainer; }

    [[nodiscard]] QColor green() const noexcept { return m_green; }
    [[nodiscard]] QColor greenContainer() const noexcept { return m_greenContainer; }
    [[nodiscard]] QColor onGreenContainer() const noexcept { return m_onGreenContainer; }
    [[nodiscard]] QColor yellow() const noexcept { return m_yellow; }
    [[nodiscard]] QColor yellowContainer() const noexcept { return m_yellowContainer; }
    [[nodiscard]] QColor onYellowContainer() const noexcept { return m_onYellowContainer; }
    [[nodiscard]] QColor red() const noexcept { return m_red; }
    [[nodiscard]] QColor redContainer() const noexcept { return m_redContainer; }
    [[nodiscard]] QColor onRedContainer() const noexcept { return m_onRedContainer; }

    [[nodiscard]] QColor hoverOverlay() const noexcept { return m_hoverOverlay; }
    [[nodiscard]] QColor pressOverlay() const noexcept { return m_pressOverlay; }
    [[nodiscard]] QColor scrim() const noexcept { return m_scrim; }
    [[nodiscard]] QVariantList accentPresets() const { return m_accentPresets; }

    Q_INVOKABLE double s(double px) const noexcept;
    Q_INVOKABLE int sp(double px) const noexcept;
    Q_INVOKABLE QColor withAlpha(const QColor &color, double alpha) const noexcept;
    Q_INVOKABLE QColor avatarBg(const QString &key) const;
    Q_INVOKABLE QColor avatarFg(const QString &key) const;
    Q_INVOKABLE void syncWindowChrome(QWindow *window) const;
    Q_INVOKABLE bool isValidHex(const QString &hex) const;

signals:
    void themeChanged();

private:
    void rebuild();

    AppSettings *m_settings = nullptr;
    bool m_smokeTestMode = false;
    bool m_dark = false;
    QString m_flavor = QStringLiteral("latte");
    QString m_accentPreset = QStringLiteral("mauve");
    QString m_customSeedColor = QStringLiteral("#8839ef");
    QString m_canvasTexture = QStringLiteral("ambient");
    double m_uiScale = 1.0;

    QColor m_crust;
    QColor m_mantle;
    QColor m_base;
    QColor m_surface0;
    QColor m_surface1;
    QColor m_surface2;
    QColor m_inputBg;
    QColor m_inputFocus;
    QColor m_divider;
    QColor m_text;
    QColor m_subtext1;
    QColor m_subtext0;
    QColor m_overlay0;

    QColor m_accent;
    QColor m_onAccent;
    QColor m_accentContainer;
    QColor m_onAccentContainer;
    QColor m_accentMutedText;

    QColor m_tertiary;
    QColor m_onTertiary;
    QColor m_tertiaryContainer;
    QColor m_onTertiaryContainer;

    QColor m_green;
    QColor m_greenContainer;
    QColor m_onGreenContainer;
    QColor m_yellow;
    QColor m_yellowContainer;
    QColor m_onYellowContainer;
    QColor m_red;
    QColor m_redContainer;
    QColor m_onRedContainer;

    QColor m_hoverOverlay;
    QColor m_pressOverlay;
    QColor m_scrim;

    QVariantList m_accentPresets;
};

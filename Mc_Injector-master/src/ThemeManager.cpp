#include "ThemeManager.h"

#include <QCryptographicHash>
#include <QVariantMap>

#include <algorithm>
#include <array>
#include <cmath>

#ifdef Q_OS_WIN
#include <windows.h>
#include <dwmapi.h>
#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif
#ifndef DWMWA_BORDER_COLOR
#define DWMWA_BORDER_COLOR 34
#endif
#ifndef DWMWA_CAPTION_COLOR
#define DWMWA_CAPTION_COLOR 35
#endif
#ifndef DWMWA_TEXT_COLOR
#define DWMWA_TEXT_COLOR 36
#endif
#endif

namespace {

struct AccentDefinition {
    const char *id;
    const char *label;
    const char *latteHex;
    const char *frappeHex;
    const char *mochaHex;
};

constexpr std::array<AccentDefinition, 8> kAccents = {{
    {"mauve",    "Mauve",    "#8839ef", "#ca9ee6", "#cba6f7"},
    {"lavender", "Lavender", "#7287fd", "#babbf1", "#b4befe"},
    {"blue",     "Blue",     "#1e66f5", "#8caaee", "#89b4fa"},
    {"teal",     "Teal",     "#179299", "#81c8be", "#94e2d5"},
    {"green",    "Green",    "#40a02b", "#a6d189", "#a6e3a1"},
    {"peach",    "Peach",    "#fe640b", "#ef9f76", "#fab387"},
    {"flamingo", "Flamingo", "#dd7878", "#eebebe", "#f2cdcd"},
    {"pink",     "Pink",     "#ea76cb", "#f4b8e4", "#f5c2e7"}
}};

double relativeLuminance(const QColor &c)
{
    const auto lin = [](double v) {
        return v <= 0.04045 ? v / 12.92 : std::pow((v + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * lin(c.redF()) + 0.7152 * lin(c.greenF()) + 0.0722 * lin(c.blueF());
}

QColor blendOver(const QColor &fg, const QColor &bg, double alpha)
{
    const double a = std::clamp(alpha, 0.0, 1.0);
    return QColor::fromRgbF(
        static_cast<float>(bg.redF() + (fg.redF() - bg.redF()) * a),
        static_cast<float>(bg.greenF() + (fg.greenF() - bg.greenF()) * a),
        static_cast<float>(bg.blueF() + (fg.blueF() - bg.blueF()) * a),
        1.0f);
}

QColor clampSeedForMode(const QColor &seed, bool dark)
{
    float h = seed.hslHueF();
    float s = seed.hslSaturationF();
    float l = seed.lightnessF();
    if (h < 0.0f) {
        h = 0.72f; // Neutral fallback -> Mauve hue
        s = 0.55f;
    }
    if (dark) {
        s = std::clamp(s, 0.52f, 0.88f);
        l = std::clamp(l, 0.72f, 0.84f);
    } else {
        s = std::clamp(s, 0.50f, 0.86f);
        l = std::clamp(l, 0.38f, 0.52f);
    }
    return QColor::fromHslF(h, s, l, 1.0f);
}

QColor deriveTertiary(const QColor &accent, bool dark)
{
    float h = accent.hslHueF();
    float s = accent.hslSaturationF();
    float l = accent.lightnessF();
    if (h < 0.0f)
        h = 0.72f;
    h = std::fmod(h + (45.0f / 360.0f), 1.0f);
    if (dark) {
        s = std::clamp(s, 0.52f, 0.84f);
        l = std::clamp(l, 0.72f, 0.82f);
    } else {
        s = std::clamp(s, 0.50f, 0.82f);
        l = std::clamp(l, 0.36f, 0.50f);
    }
    return QColor::fromHslF(h, s, l, 1.0f);
}

QColor deriveOnColor(const QColor &bg, const QColor &crust)
{
    return relativeLuminance(bg) >= 0.38 ? crust : QColor(QStringLiteral("#ffffff"));
}

QColor deriveOnContainer(const QColor &accent, bool dark)
{
    float h = accent.hslHueF();
    float s = accent.hslSaturationF();
    if (h < 0.0f)
        h = 0.72f;
    if (dark) {
        return QColor::fromHslF(h, std::clamp(s, 0.45f, 0.90f), 0.88f, 1.0f);
    }
    return QColor::fromHslF(h, std::clamp(s, 0.52f, 0.92f), 0.27f, 1.0f);
}

QColor deriveMutedContainerText(const QColor &accent, const QColor &subtext, bool dark)
{
    const QColor onCont = deriveOnContainer(accent, dark);
    return blendOver(subtext, onCont, 0.35);
}

std::size_t stableAvatarBucket(const QString &key)
{
    const QByteArray digest = QCryptographicHash::hash(
        key.toUtf8(), QCryptographicHash::Sha256);
    if (digest.size() < 4)
        return 0;
    const quint32 value =
        (static_cast<quint8>(digest[0]) << 24)
        | (static_cast<quint8>(digest[1]) << 16)
        | (static_cast<quint8>(digest[2]) << 8)
        | static_cast<quint8>(digest[3]);
    return static_cast<std::size_t>(value % 8U);
}

} // namespace

ThemeManager::ThemeManager(AppSettings *settings, bool smokeTestMode, QObject *parent)
    : QObject(parent)
    , m_settings(settings)
    , m_smokeTestMode(smokeTestMode)
{
    if (m_settings) {
        connect(m_settings, &AppSettings::themeFlavorChanged, this, &ThemeManager::rebuild);
        connect(m_settings, &AppSettings::darkThemeChanged, this, &ThemeManager::rebuild);
        connect(m_settings, &AppSettings::accentPresetChanged, this, &ThemeManager::rebuild);
        connect(m_settings, &AppSettings::customSeedColorChanged, this, &ThemeManager::rebuild);
        connect(m_settings, &AppSettings::uiScaleChanged, this, &ThemeManager::rebuild);
        connect(m_settings, &AppSettings::canvasTextureChanged, this, &ThemeManager::rebuild);
    }
    rebuild();
}

void ThemeManager::rebuild()
{
    if (m_settings) {
        m_flavor = m_settings->themeFlavor();
        m_dark = m_settings->darkTheme();
        m_accentPreset = m_settings->accentPreset();
        m_customSeedColor = m_settings->customSeedColor();
        m_uiScale = m_settings->uiScale();
        m_canvasTexture = m_settings->canvasTexture();
    }

    if (m_flavor == QLatin1StringView("warm")) {
        m_dark = false;
        m_crust      = QColor(QStringLiteral("#efeae3"));
        m_mantle     = QColor(QStringLiteral("#f7f3ec"));
        m_base       = QColor(QStringLiteral("#fffdf9"));
        m_surface0   = QColor(QStringLiteral("#f0eae0"));
        m_surface1   = QColor(QStringLiteral("#e7dfd3"));
        m_surface2   = QColor(QStringLiteral("#cac1b4"));
        m_inputBg    = QColor(QStringLiteral("#f2ece3"));
        m_inputFocus = QColor(QStringLiteral("#fffdf9"));
        m_divider    = QColor(QStringLiteral("#e6dfd4"));
        m_text       = QColor(QStringLiteral("#575279"));
        m_subtext1   = QColor(QStringLiteral("#686387"));
        m_subtext0   = QColor(QStringLiteral("#797593"));
        m_overlay0   = QColor(QStringLiteral("#9893a5"));
        m_green      = QColor(QStringLiteral("#3b9631"));
        m_yellow     = QColor(QStringLiteral("#c87d14"));
        m_red        = QColor(QStringLiteral("#cc2e4d"));
    } else if (m_flavor == QLatin1StringView("frappe")) {
        m_dark = true;
        m_crust      = QColor(QStringLiteral("#232634"));
        m_mantle     = QColor(QStringLiteral("#292c3c"));
        m_base       = QColor(QStringLiteral("#303446"));
        m_surface0   = QColor(QStringLiteral("#414559"));
        m_surface1   = QColor(QStringLiteral("#51576d"));
        m_surface2   = QColor(QStringLiteral("#626880"));
        m_inputBg    = QColor(QStringLiteral("#383b4d"));
        m_inputFocus = QColor(QStringLiteral("#323547"));
        m_divider    = QColor(QStringLiteral("#3b3f52"));
        m_text       = QColor(QStringLiteral("#c6d0f5"));
        m_subtext1   = QColor(QStringLiteral("#b5bfe2"));
        m_subtext0   = QColor(QStringLiteral("#a5adce"));
        m_overlay0   = QColor(QStringLiteral("#737994"));
        m_green      = QColor(QStringLiteral("#a6d189"));
        m_yellow     = QColor(QStringLiteral("#e5c890"));
        m_red        = QColor(QStringLiteral("#e78284"));
    } else if (m_flavor == QLatin1StringView("mocha")) {
        m_dark = true;
        m_crust      = QColor(QStringLiteral("#11111b"));
        m_mantle     = QColor(QStringLiteral("#181825"));
        m_base       = QColor(QStringLiteral("#1e1e2e"));
        m_surface0   = QColor(QStringLiteral("#313244"));
        m_surface1   = QColor(QStringLiteral("#45475a"));
        m_surface2   = QColor(QStringLiteral("#585b70"));
        m_inputBg    = QColor(QStringLiteral("#2b2c3d"));
        m_inputFocus = QColor(QStringLiteral("#252636"));
        m_divider    = QColor(QStringLiteral("#313244"));
        m_text       = QColor(QStringLiteral("#cdd6f4"));
        m_subtext1   = QColor(QStringLiteral("#bac2de"));
        m_subtext0   = QColor(QStringLiteral("#a6adc8"));
        m_overlay0   = QColor(QStringLiteral("#6c7086"));
        m_green      = QColor(QStringLiteral("#a6e3a1"));
        m_yellow     = QColor(QStringLiteral("#f9e2af"));
        m_red        = QColor(QStringLiteral("#f38ba8"));
    } else {
        // Default: Catppuccin Latte (crisp cool light)
        m_flavor = QStringLiteral("latte");
        m_dark = false;
        m_crust      = QColor(QStringLiteral("#ebedf3"));
        m_mantle     = QColor(QStringLiteral("#f4f6fa"));
        m_base       = QColor(QStringLiteral("#ffffff"));
        m_surface0   = QColor(QStringLiteral("#eef0f6"));
        m_surface1   = QColor(QStringLiteral("#e4e7f0"));
        m_surface2   = QColor(QStringLiteral("#bcc0cc"));
        m_inputBg    = QColor(QStringLiteral("#eef0f6"));
        m_inputFocus = QColor(QStringLiteral("#ffffff"));
        m_divider    = QColor(QStringLiteral("#e2e5ee"));
        m_text       = QColor(QStringLiteral("#4c4f69"));
        m_subtext1   = QColor(QStringLiteral("#5c5f77"));
        m_subtext0   = QColor(QStringLiteral("#6c6f85"));
        m_overlay0   = QColor(QStringLiteral("#8c8fa1"));
        m_green      = QColor(QStringLiteral("#40a02b"));
        m_yellow     = QColor(QStringLiteral("#df8e1d"));
        m_red        = QColor(QStringLiteral("#d20f39"));
    }

    // Populate preset swatch list for the current flavor
    m_accentPresets.clear();
    QColor chosenAccent;
    for (const auto &def : kAccents) {
        const QColor swatch(
            m_flavor == QLatin1StringView("frappe") ? QString::fromLatin1(def.frappeHex)
            : (m_dark ? QString::fromLatin1(def.mochaHex) : QString::fromLatin1(def.latteHex)));
        QVariantMap entry;
        entry.insert(QStringLiteral("id"), QString::fromLatin1(def.id));
        entry.insert(QStringLiteral("label"), QString::fromLatin1(def.label));
        entry.insert(QStringLiteral("color"), swatch);
        m_accentPresets.append(entry);
        if (m_accentPreset == QLatin1StringView(def.id))
            chosenAccent = swatch;
    }

    if (m_accentPreset == QLatin1StringView("custom") || !chosenAccent.isValid()) {
        const QColor seed(m_customSeedColor);
        chosenAccent = clampSeedForMode(seed.isValid() ? seed : QColor(QStringLiteral("#8839ef")), m_dark);
    }

    const double containerAlpha = m_dark ? 0.18 : 0.14;
    m_accent = chosenAccent;
    m_onAccent = deriveOnColor(m_accent, m_crust);
    m_accentContainer = blendOver(m_accent, m_base, containerAlpha);
    m_onAccentContainer = deriveOnContainer(m_accent, m_dark);
    m_accentMutedText = deriveMutedContainerText(m_accent, m_subtext0, m_dark);

    m_tertiary = deriveTertiary(m_accent, m_dark);
    m_onTertiary = deriveOnColor(m_tertiary, m_crust);
    m_tertiaryContainer = blendOver(m_tertiary, m_base, containerAlpha);
    m_onTertiaryContainer = deriveOnContainer(m_tertiary, m_dark);

    m_greenContainer = blendOver(m_green, m_base, m_dark ? 0.16 : 0.13);
    m_onGreenContainer = deriveOnContainer(m_green, m_dark);
    m_yellowContainer = blendOver(m_yellow, m_base, m_dark ? 0.16 : 0.14);
    m_onYellowContainer = deriveOnContainer(m_yellow, m_dark);
    m_redContainer = blendOver(m_red, m_base, m_dark ? 0.18 : 0.12);
    m_onRedContainer = deriveOnContainer(m_red, m_dark);

    m_hoverOverlay = withAlpha(m_text, m_dark ? 0.08 : 0.07);
    m_pressOverlay = withAlpha(m_text, m_dark ? 0.14 : 0.12);
    m_scrim = QColor::fromRgbF(0.05f, 0.05f, 0.09f, m_dark ? 0.62f : 0.42f);

    emit themeChanged();
}

double ThemeManager::s(double px) const noexcept
{
    return std::round(px * m_uiScale * 2.0) / 2.0;
}

int ThemeManager::sp(double px) const noexcept
{
    return std::max(1, static_cast<int>(std::lround(px * m_uiScale)));
}

QColor ThemeManager::withAlpha(const QColor &color, double alpha) const noexcept
{
    QColor copy = color;
    copy.setAlphaF(static_cast<float>(std::clamp(alpha, 0.0, 1.0)));
    return copy;
}

QColor ThemeManager::avatarBg(const QString &key) const
{
    const std::size_t bucket = stableAvatarBucket(key);
    const auto &def = kAccents[bucket];
    const QColor hue(
        m_flavor == QLatin1StringView("frappe") ? QString::fromLatin1(def.frappeHex)
        : (m_dark ? QString::fromLatin1(def.mochaHex) : QString::fromLatin1(def.latteHex)));
    return blendOver(hue, m_base, m_dark ? 0.18 : 0.15);
}

QColor ThemeManager::avatarFg(const QString &key) const
{
    const std::size_t bucket = stableAvatarBucket(key);
    const auto &def = kAccents[bucket];
    const QColor hue(
        m_flavor == QLatin1StringView("frappe") ? QString::fromLatin1(def.frappeHex)
        : (m_dark ? QString::fromLatin1(def.mochaHex) : QString::fromLatin1(def.latteHex)));
    return deriveOnContainer(hue, m_dark);
}

bool ThemeManager::isValidHex(const QString &hex) const
{
    QString t = hex.trimmed();
    if (!t.startsWith(QLatin1Char('#')))
        t.prepend(QLatin1Char('#'));
    return (t.size() == 7) && QColor(t).isValid();
}

void ThemeManager::syncWindowChrome(QWindow *window) const
{
#ifdef Q_OS_WIN
    if (!window)
        return;
    const HWND hwnd = reinterpret_cast<HWND>(window->winId());
    if (!hwnd)
        return;
    const BOOL darkMode = m_dark ? TRUE : FALSE;
    ::DwmSetWindowAttribute(hwnd, DWMWA_USE_IMMERSIVE_DARK_MODE, &darkMode, sizeof(darkMode));
    const COLORREF captionColor = RGB(m_crust.red(), m_crust.green(), m_crust.blue());
    ::DwmSetWindowAttribute(hwnd, DWMWA_CAPTION_COLOR, &captionColor, sizeof(captionColor));
    const COLORREF textColor = RGB(m_text.red(), m_text.green(), m_text.blue());
    ::DwmSetWindowAttribute(hwnd, DWMWA_TEXT_COLOR, &textColor, sizeof(textColor));
    const COLORREF borderColor = RGB(m_divider.red(), m_divider.green(), m_divider.blue());
    ::DwmSetWindowAttribute(hwnd, DWMWA_BORDER_COLOR, &borderColor, sizeof(borderColor));
#else
    Q_UNUSED(window);
#endif
}

#include "AppSettings.h"

#include <QColor>
#include <QSettings>
#include <QVariant>

#include <algorithm>
#include <cmath>

namespace {
constexpr auto kNavigationPaneWidth = "ui/navigationPaneWidth";
constexpr auto kMenuHotkey = "overlay/menuHotkey";
constexpr auto kGuiScaleIndex = "overlay/guiScaleIndex";
constexpr auto kProcessAutoRefresh = "scanner/autoRefresh";
constexpr auto kDarkTheme = "ui/darkTheme";
constexpr auto kThemeFlavor = "ui/themeFlavor";
constexpr auto kAccentPreset = "ui/accentPreset";
constexpr auto kCustomSeedColor = "ui/customSeedColor";
constexpr auto kUiScale = "ui/uiScale";
constexpr auto kCanvasTexture = "ui/canvasTexture";
constexpr auto kWindowWidth = "ui/windowWidth";
constexpr auto kWindowHeight = "ui/windowHeight";

bool isDarkFlavor(const QString &flavor)
{
    return flavor == QLatin1StringView("frappe") || flavor == QLatin1StringView("mocha");
}

QString normalizeFlavor(const QString &flavor, bool fallbackDark)
{
    const QString lowered = flavor.trimmed().toLower();
    if (lowered == QLatin1StringView("latte")
        || lowered == QLatin1StringView("warm")
        || lowered == QLatin1StringView("frappe")
        || lowered == QLatin1StringView("mocha")) {
        return lowered;
    }
    return fallbackDark ? QStringLiteral("mocha") : QStringLiteral("latte");
}

QString normalizeAccent(const QString &preset)
{
    const QString lowered = preset.trimmed().toLower();
    static const QStringList kPresets = {
        QStringLiteral("mauve"),
        QStringLiteral("lavender"),
        QStringLiteral("blue"),
        QStringLiteral("teal"),
        QStringLiteral("green"),
        QStringLiteral("peach"),
        QStringLiteral("flamingo"),
        QStringLiteral("pink"),
        QStringLiteral("custom")
    };
    return kPresets.contains(lowered) ? lowered : QStringLiteral("mauve");
}

QString normalizeTexture(const QString &texture)
{
    const QString lowered = texture.trimmed().toLower();
    if (lowered == QLatin1StringView("solid")
        || lowered == QLatin1StringView("dots")
        || lowered == QLatin1StringView("ambient")) {
        return lowered;
    }
    return QStringLiteral("ambient");
}

double normalizeUiScale(double scale)
{
    if (!std::isfinite(scale))
        return 1.0;
    constexpr double kSteps[] = {0.90, 1.00, 1.15, 1.30};
    double best = kSteps[1];
    double bestDiff = std::abs(scale - best);
    for (double step : kSteps) {
        const double diff = std::abs(scale - step);
        if (diff < bestDiff) {
            bestDiff = diff;
            best = step;
        }
    }
    return best;
}

QString normalizeHexColor(const QString &hex)
{
    QString trimmed = hex.trimmed();
    if (!trimmed.startsWith(QLatin1Char('#')))
        trimmed.prepend(QLatin1Char('#'));
    const QColor parsed(trimmed);
    if (!parsed.isValid())
        return QStringLiteral("#8839ef");
    return parsed.name(QColor::HexRgb);
}
} // namespace

AppSettings::AppSettings(QObject *parent)
    : QObject(parent)
{
    QSettings settings;
    m_navigationPaneWidth = std::clamp(
        settings.value(QLatin1StringView(kNavigationPaneWidth), 236.0).toDouble(),
        208.0, 320.0);
    m_menuHotkey = std::clamp(
        settings.value(QLatin1StringView(kMenuHotkey), 0xDE).toInt(), 0, 254);
    m_guiScaleIndex = std::clamp(
        settings.value(QLatin1StringView(kGuiScaleIndex), 1).toInt(), 0, 3);
    m_processAutoRefresh = settings.value(
        QLatin1StringView(kProcessAutoRefresh), false).toBool();
    m_darkTheme = settings.value(
        QLatin1StringView(kDarkTheme), false).toBool();

    const QString storedFlavor = settings.value(QLatin1StringView(kThemeFlavor)).toString();
    m_themeFlavor = normalizeFlavor(storedFlavor, m_darkTheme);
    if (storedFlavor.isEmpty()) {
        m_themeFlavor = m_darkTheme ? QStringLiteral("mocha") : QStringLiteral("latte");
    } else {
        m_darkTheme = isDarkFlavor(m_themeFlavor);
    }
    if (m_darkTheme)
        m_lastDarkFlavor = m_themeFlavor;
    else
        m_lastLightFlavor = m_themeFlavor;

    m_accentPreset = normalizeAccent(
        settings.value(QLatin1StringView(kAccentPreset), QStringLiteral("mauve")).toString());
    m_customSeedColor = normalizeHexColor(
        settings.value(QLatin1StringView(kCustomSeedColor), QStringLiteral("#8839ef")).toString());
    m_uiScale = normalizeUiScale(
        settings.value(QLatin1StringView(kUiScale), 1.0).toDouble());
    m_canvasTexture = normalizeTexture(
        settings.value(QLatin1StringView(kCanvasTexture), QStringLiteral("ambient")).toString());
    m_windowWidth = std::clamp(settings.value(
        QLatin1StringView(kWindowWidth), 1420).toInt(), 1040, 7680);
    m_windowHeight = std::clamp(settings.value(
        QLatin1StringView(kWindowHeight), 880).toInt(), 680, 4320);
}

void AppSettings::store(const char *key, const QVariant &value)
{
    QSettings settings;
    settings.setValue(QLatin1StringView(key), value);
    settings.sync();
}

void AppSettings::setNavigationPaneWidth(const double width)
{
    if (!std::isfinite(width))
        return;
    const double bounded = std::clamp(width, 208.0, 320.0);
    if (qFuzzyCompare(m_navigationPaneWidth, bounded))
        return;
    m_navigationPaneWidth = bounded;
    store(kNavigationPaneWidth, bounded);
    emit navigationPaneWidthChanged();
}

void AppSettings::setMenuHotkey(const int virtualKey)
{
    if ((virtualKey != 0 && virtualKey < 8) || virtualKey > 254 || virtualKey == m_menuHotkey)
        return;
    m_menuHotkey = virtualKey;
    store(kMenuHotkey, virtualKey);
    emit menuHotkeyChanged();
}

void AppSettings::setGuiScaleIndex(const int index)
{
    const int bounded = std::clamp(index, 0, 3);
    if (bounded == m_guiScaleIndex)
        return;
    m_guiScaleIndex = bounded;
    store(kGuiScaleIndex, bounded);
    emit guiScaleIndexChanged();
}

void AppSettings::setProcessAutoRefresh(const bool enabled)
{
    if (enabled == m_processAutoRefresh)
        return;
    m_processAutoRefresh = enabled;
    store(kProcessAutoRefresh, enabled);
    emit processAutoRefreshChanged();
}

void AppSettings::setDarkTheme(const bool enabled)
{
    const QString targetFlavor = enabled ? m_lastDarkFlavor : m_lastLightFlavor;
    const bool darkChanged = (enabled != m_darkTheme);
    const bool flavorChanged = (targetFlavor != m_themeFlavor);
    if (!darkChanged && !flavorChanged)
        return;
    m_darkTheme = enabled;
    m_themeFlavor = targetFlavor;
    store(kDarkTheme, enabled);
    store(kThemeFlavor, targetFlavor);
    if (flavorChanged)
        emit themeFlavorChanged();
    if (darkChanged)
        emit darkThemeChanged();
}

void AppSettings::setThemeFlavor(const QString &flavor)
{
    const QString normalized = normalizeFlavor(flavor, m_darkTheme);
    const bool nextDark = isDarkFlavor(normalized);
    if (nextDark)
        m_lastDarkFlavor = normalized;
    else
        m_lastLightFlavor = normalized;

    const bool flavorChanged = (normalized != m_themeFlavor);
    const bool darkChanged = (nextDark != m_darkTheme);
    if (!flavorChanged && !darkChanged)
        return;
    m_themeFlavor = normalized;
    m_darkTheme = nextDark;
    store(kThemeFlavor, normalized);
    store(kDarkTheme, nextDark);
    if (flavorChanged)
        emit themeFlavorChanged();
    if (darkChanged)
        emit darkThemeChanged();
}

void AppSettings::setAccentPreset(const QString &preset)
{
    const QString normalized = normalizeAccent(preset);
    if (normalized == m_accentPreset)
        return;
    m_accentPreset = normalized;
    store(kAccentPreset, normalized);
    emit accentPresetChanged();
}

void AppSettings::setCustomSeedColor(const QString &hexColor)
{
    const QString normalized = normalizeHexColor(hexColor);
    const bool colorChanged = (normalized != m_customSeedColor);
    m_customSeedColor = normalized;
    if (colorChanged) {
        store(kCustomSeedColor, normalized);
        emit customSeedColorChanged();
    }
    if (m_accentPreset != QLatin1StringView("custom")) {
        m_accentPreset = QStringLiteral("custom");
        store(kAccentPreset, m_accentPreset);
        emit accentPresetChanged();
    }
}

void AppSettings::setUiScale(const double scale)
{
    const double normalized = normalizeUiScale(scale);
    if (qFuzzyCompare(normalized, m_uiScale))
        return;
    m_uiScale = normalized;
    store(kUiScale, normalized);
    emit uiScaleChanged();
}

void AppSettings::setCanvasTexture(const QString &texture)
{
    const QString normalized = normalizeTexture(texture);
    if (normalized == m_canvasTexture)
        return;
    m_canvasTexture = normalized;
    store(kCanvasTexture, normalized);
    emit canvasTextureChanged();
}

void AppSettings::setWindowWidth(const int width)
{
    const int bounded = std::clamp(width, 1040, 7680);
    if (bounded == m_windowWidth)
        return;
    m_windowWidth = bounded;
    store(kWindowWidth, bounded);
    emit windowWidthChanged();
}

void AppSettings::setWindowHeight(const int height)
{
    const int bounded = std::clamp(height, 680, 4320);
    if (bounded == m_windowHeight)
        return;
    m_windowHeight = bounded;
    store(kWindowHeight, bounded);
    emit windowHeightChanged();
}

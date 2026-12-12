#pragma once

#include <imgui.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <string_view>

namespace mcoverlay::ui {

enum class CatppuccinFlavor : int {
    Latte  = 0,
    Warm   = 1,
    Frappe = 2,
    Mocha  = 3
};

enum class CanvasTextureMode : int {
    Solid   = 0,
    Dots    = 1,
    Ambient = 2
};

struct AccentPresetDef {
    const char* name;
    std::uint32_t latteRgb;
    std::uint32_t frappeRgb;
    std::uint32_t mochaRgb;
};

inline constexpr std::array<AccentPresetDef, 8U> kAccentPresets{{
    {"Mauve",    0x8839EFU, 0xCA9EE6U, 0xCBA6F7U},
    {"Lavender", 0x7287FDU, 0xBABBF1U, 0xB4BEFEU},
    {"Blue",     0x1E66F5U, 0x8CAAEEU, 0x89B4FAU},
    {"Teal",     0x179299U, 0x81C8BEU, 0x94E2D5U},
    {"Green",    0x40A02BU, 0xA6D189U, 0xA6E3A1U},
    {"Peach",    0xFE640BU, 0xEF9F76U, 0xFAB387U},
    {"Flamingo", 0xDD7878U, 0xEEBEBEU, 0xF2CDCDU},
    {"Pink",     0xEA76CBU, 0xF4B8E4U, 0xF5C2E7U}
}};

struct CatppuccinPalette {
    bool dark = true;
    // 4-tier Catppuccin spatial luminance hierarchy
    ImVec4 crust{};
    ImVec4 mantle{};
    ImVec4 base{};
    ImVec4 surface0{};
    ImVec4 surface1{};
    ImVec4 surface2{};
    ImVec4 inputBg{};
    ImVec4 inputFocus{};
    ImVec4 divider{};
    ImVec4 text{};
    ImVec4 subtext1{};
    ImVec4 subtext0{};
    ImVec4 overlay0{};

    // Material 3 Primary Tonal Tokens
    ImVec4 accent{};
    ImVec4 onAccent{};
    ImVec4 accentContainer{};
    ImVec4 onAccentContainer{};

    // Material 3 Derived Tertiary (+45 deg HSL) Tokens
    ImVec4 tertiary{};
    ImVec4 onTertiary{};
    ImVec4 tertiaryContainer{};
    ImVec4 onTertiaryContainer{};

    // Semantic Status Tokens
    ImVec4 green{};
    ImVec4 greenContainer{};
    ImVec4 onGreenContainer{};
    ImVec4 yellow{};
    ImVec4 yellowContainer{};
    ImVec4 onYellowContainer{};
    ImVec4 red{};
    ImVec4 redContainer{};
    ImVec4 onRedContainer{};

    // State Layer Overlays
    ImVec4 hoverOverlay{};
    ImVec4 pressOverlay{};
};

namespace theme_detail {

inline ImVec4 hexColor(std::uint32_t rgb, float alpha = 1.0F) noexcept
{
    return ImVec4(
        static_cast<float>((rgb >> 16U) & 0xFFU) / 255.0F,
        static_cast<float>((rgb >> 8U) & 0xFFU) / 255.0F,
        static_cast<float>(rgb & 0xFFU) / 255.0F,
        alpha);
}

inline ImVec4 blendVec4(const ImVec4& a, const ImVec4& b, float t) noexcept
{
    const float k = std::clamp(t, 0.0F, 1.0F);
    return ImVec4(
        a.x + (b.x - a.x) * k,
        a.y + (b.y - a.y) * k,
        a.z + (b.z - a.z) * k,
        a.w + (b.w - a.w) * k);
}

inline ImVec4 blendOverOpaque(const ImVec4& fg, const ImVec4& bg, float alpha) noexcept
{
    const float k = std::clamp(alpha, 0.0F, 1.0F);
    return ImVec4(
        bg.x + (fg.x - bg.x) * k,
        bg.y + (fg.y - bg.y) * k,
        bg.z + (fg.z - bg.z) * k,
        1.0F);
}

inline float srgbLuminance(const ImVec4& c) noexcept
{
    const auto lin = [](float v) noexcept {
        return v <= 0.04045F ? v / 12.92F : std::pow((v + 0.055F) / 1.055F, 2.4F);
    };
    return 0.2126F * lin(c.x) + 0.7152F * lin(c.y) + 0.0722F * lin(c.z);
}

inline void rgbToHsl(float r, float g, float b, float& h, float& s, float& l) noexcept
{
    const float maxV = std::max({r, g, b});
    const float minV = std::min({r, g, b});
    l = (maxV + minV) * 0.5F;
    const float d = maxV - minV;
    if (d < 1.0e-5F) {
        h = -1.0F;
        s = 0.0F;
        return;
    }
    s = l > 0.5F ? d / (2.0F - maxV - minV) : d / (maxV + minV);
    if (maxV == r) h = (g - b) / d + (g < b ? 6.0F : 0.0F);
    else if (maxV == g) h = (b - r) / d + 2.0F;
    else h = (r - g) / d + 4.0F;
    h /= 6.0F;
}

inline ImVec4 hslToRgb(float h, float s, float l, float a = 1.0F) noexcept
{
    const auto hue2rgb = [](float p, float q, float t) noexcept {
        if (t < 0.0F) t += 1.0F;
        if (t > 1.0F) t -= 1.0F;
        if (t < 1.0F / 6.0F) return p + (q - p) * 6.0F * t;
        if (t < 0.5F) return q;
        if (t < 2.0F / 3.0F) return p + (q - p) * (2.0F / 3.0F - t) * 6.0F;
        return p;
    };
    if (s <= 1.0e-5F) return ImVec4(l, l, l, a);
    const float q = l < 0.5F ? l * (1.0F + s) : l + s - l * s;
    const float p = 2.0F * l - q;
    return ImVec4(
        hue2rgb(p, q, h + 1.0F / 3.0F),
        hue2rgb(p, q, h),
        hue2rgb(p, q, h - 1.0F / 3.0F),
        a);
}

inline ImVec4 clampSeedForMode(std::uint32_t seedRgb, bool dark) noexcept
{
    const ImVec4 raw = hexColor(seedRgb);
    float h = 0.0F, s = 0.0F, l = 0.0F;
    rgbToHsl(raw.x, raw.y, raw.z, h, s, l);
    if (h < 0.0F) { h = 0.72F; s = 0.55F; }
    if (dark) {
        s = std::clamp(s, 0.52F, 0.88F);
        l = std::clamp(l, 0.72F, 0.84F);
    } else {
        s = std::clamp(s, 0.50F, 0.86F);
        l = std::clamp(l, 0.38F, 0.52F);
    }
    return hslToRgb(h, s, l);
}

inline ImVec4 deriveTertiaryColor(const ImVec4& accent, bool dark) noexcept
{
    float h = 0.0F, s = 0.0F, l = 0.0F;
    rgbToHsl(accent.x, accent.y, accent.z, h, s, l);
    if (h < 0.0F) h = 0.72F;
    h = std::fmod(h + 45.0F / 360.0F, 1.0F);
    if (dark) {
        s = std::clamp(s, 0.52F, 0.84F);
        l = std::clamp(l, 0.72F, 0.82F);
    } else {
        s = std::clamp(s, 0.50F, 0.82F);
        l = std::clamp(l, 0.36F, 0.50F);
    }
    return hslToRgb(h, s, l);
}

inline ImVec4 deriveOnAccent(const ImVec4& bg, const ImVec4& crust) noexcept
{
    return srgbLuminance(bg) >= 0.38F ? crust : ImVec4(1.0F, 1.0F, 1.0F, 1.0F);
}

inline ImVec4 deriveOnContainer(const ImVec4& hueColor, bool dark) noexcept
{
    float h = 0.0F, s = 0.0F, l = 0.0F;
    rgbToHsl(hueColor.x, hueColor.y, hueColor.z, h, s, l);
    if (h < 0.0F) h = 0.72F;
    return hslToRgb(h, std::clamp(s, 0.48F, 0.92F), dark ? 0.88F : 0.27F);
}

} // namespace theme_detail

inline bool isDarkFlavor(CatppuccinFlavor flavor) noexcept
{
    return flavor == CatppuccinFlavor::Frappe || flavor == CatppuccinFlavor::Mocha;
}

inline std::uint32_t presetAccentRgb(int presetIndex, CatppuccinFlavor flavor) noexcept
{
    const auto idx = static_cast<std::size_t>(std::clamp(presetIndex, 0, 7));
    const auto& def = kAccentPresets[idx];
    if (flavor == CatppuccinFlavor::Frappe) return def.frappeRgb;
    return isDarkFlavor(flavor) ? def.mochaRgb : def.latteRgb;
}

inline CatppuccinPalette buildCatppuccinPalette(CatppuccinFlavor flavor,
                                                std::uint32_t seedAccentRgb) noexcept
{
    using namespace theme_detail;
    CatppuccinPalette p{};
    if (flavor == CatppuccinFlavor::Latte) {
        p.dark       = false;
        p.crust      = hexColor(0xEBEDF3U);
        p.mantle     = hexColor(0xF4F6FAU);
        p.base       = hexColor(0xFFFFFFU);
        p.surface0   = hexColor(0xEEF0F6U);
        p.surface1   = hexColor(0xE4E7F0U);
        p.surface2   = hexColor(0xBCC0CCU);
        p.inputBg    = hexColor(0xEEF0F6U);
        p.inputFocus = hexColor(0xFFFFFFU);
        p.divider    = hexColor(0xE2E5EEU);
        p.text       = hexColor(0x4C4F69U);
        p.subtext1   = hexColor(0x5C5F77U);
        p.subtext0   = hexColor(0x6C6F85U);
        p.overlay0   = hexColor(0x8C8FA1U);
        p.green      = hexColor(0x40A02BU);
        p.yellow     = hexColor(0xDF8E1DU);
        p.red        = hexColor(0xD20F39U);
    } else if (flavor == CatppuccinFlavor::Warm) {
        p.dark       = false;
        p.crust      = hexColor(0xEFEAE3U);
        p.mantle     = hexColor(0xF7F3ECU);
        p.base       = hexColor(0xFFFDF9U);
        p.surface0   = hexColor(0xF0EAE0U);
        p.surface1   = hexColor(0xE7DFD3U);
        p.surface2   = hexColor(0xCAC1B4U);
        p.inputBg    = hexColor(0xF2ECE3U);
        p.inputFocus = hexColor(0xFFFDF9U);
        p.divider    = hexColor(0xE6DFD4U);
        p.text       = hexColor(0x575279U);
        p.subtext1   = hexColor(0x686387U);
        p.subtext0   = hexColor(0x797593U);
        p.overlay0   = hexColor(0x9893A5U);
        p.green      = hexColor(0x3B9631U);
        p.yellow     = hexColor(0xC87D14U);
        p.red        = hexColor(0xCC2E4DU);
    } else if (flavor == CatppuccinFlavor::Frappe) {
        p.dark       = true;
        p.crust      = hexColor(0x232634U);
        p.mantle     = hexColor(0x292C3CU);
        p.base       = hexColor(0x303446U);
        p.surface0   = hexColor(0x414559U);
        p.surface1   = hexColor(0x51576DU);
        p.surface2   = hexColor(0x626880U);
        p.inputBg    = hexColor(0x383B4DU);
        p.inputFocus = hexColor(0x323547U);
        p.divider    = hexColor(0x3B3F52U);
        p.text       = hexColor(0xC6D0F5U);
        p.subtext1   = hexColor(0xB5BFE2U);
        p.subtext0   = hexColor(0xA5ADCEU);
        p.overlay0   = hexColor(0x737994U);
        p.green      = hexColor(0xA6D189U);
        p.yellow     = hexColor(0xE5C890U);
        p.red        = hexColor(0xE78284U);
    } else {
        p.dark       = true;
        p.crust      = hexColor(0x11111BU);
        p.mantle     = hexColor(0x181825U);
        p.base       = hexColor(0x1E1E2EU);
        p.surface0   = hexColor(0x313244U);
        p.surface1   = hexColor(0x45475AU);
        p.surface2   = hexColor(0x585B70U);
        p.inputBg    = hexColor(0x2B2C3DU);
        p.inputFocus = hexColor(0x252636U);
        p.divider    = hexColor(0x313244U);
        p.text       = hexColor(0xCDD6F4U);
        p.subtext1   = hexColor(0xBAC2DEU);
        p.subtext0   = hexColor(0xA6ADC8U);
        p.overlay0   = hexColor(0x6C7086U);
        p.green      = hexColor(0xA6E3A1U);
        p.yellow     = hexColor(0xF9E2AFU);
        p.red        = hexColor(0xF38BA8U);
    }

    // Check if seed matches any preset across flavors so switching Light/Dark
    // keeps the exact Catppuccin-calibrated variant for that hue.
    ImVec4 resolvedAccent{};
    bool matchedPreset = false;
    for (const auto& def : kAccentPresets) {
        if (seedAccentRgb == def.latteRgb || seedAccentRgb == def.frappeRgb ||
            seedAccentRgb == def.mochaRgb) {
            const std::uint32_t calibrated = (flavor == CatppuccinFlavor::Frappe)
                ? def.frappeRgb : (p.dark ? def.mochaRgb : def.latteRgb);
            resolvedAccent = hexColor(calibrated);
            matchedPreset = true;
            break;
        }
    }
    if (!matchedPreset) {
        resolvedAccent = clampSeedForMode(seedAccentRgb, p.dark);
    }

    const float containerAlpha = p.dark ? 0.18F : 0.14F;
    p.accent = resolvedAccent;
    p.onAccent = deriveOnAccent(p.accent, p.crust);
    p.accentContainer = blendOverOpaque(p.accent, p.base, containerAlpha);
    p.onAccentContainer = deriveOnContainer(p.accent, p.dark);

    p.tertiary = deriveTertiaryColor(p.accent, p.dark);
    p.onTertiary = deriveOnAccent(p.tertiary, p.crust);
    p.tertiaryContainer = blendOverOpaque(p.tertiary, p.base, containerAlpha);
    p.onTertiaryContainer = deriveOnContainer(p.tertiary, p.dark);

    p.greenContainer = blendOverOpaque(p.green, p.base, p.dark ? 0.16F : 0.13F);
    p.onGreenContainer = deriveOnContainer(p.green, p.dark);
    p.yellowContainer = blendOverOpaque(p.yellow, p.base, p.dark ? 0.16F : 0.14F);
    p.onYellowContainer = deriveOnContainer(p.yellow, p.dark);
    p.redContainer = blendOverOpaque(p.red, p.base, p.dark ? 0.18F : 0.12F);
    p.onRedContainer = deriveOnContainer(p.red, p.dark);

    p.hoverOverlay = ImVec4(p.text.x, p.text.y, p.text.z, p.dark ? 0.08F : 0.07F);
    p.pressOverlay = ImVec4(p.text.x, p.text.y, p.text.z, p.dark ? 0.14F : 0.12F);
    return p;
}

inline CatppuccinPalette mixPalettes(const CatppuccinPalette& a,
                                     const CatppuccinPalette& b,
                                     float t) noexcept
{
    using theme_detail::blendVec4;
    const float k = std::clamp(t, 0.0F, 1.0F);
    CatppuccinPalette r{};
    r.dark                = k < 0.5F ? a.dark : b.dark;
    r.crust               = blendVec4(a.crust, b.crust, k);
    r.mantle              = blendVec4(a.mantle, b.mantle, k);
    r.base                = blendVec4(a.base, b.base, k);
    r.surface0            = blendVec4(a.surface0, b.surface0, k);
    r.surface1            = blendVec4(a.surface1, b.surface1, k);
    r.surface2            = blendVec4(a.surface2, b.surface2, k);
    r.inputBg             = blendVec4(a.inputBg, b.inputBg, k);
    r.inputFocus          = blendVec4(a.inputFocus, b.inputFocus, k);
    r.divider             = blendVec4(a.divider, b.divider, k);
    r.text                = blendVec4(a.text, b.text, k);
    r.subtext1            = blendVec4(a.subtext1, b.subtext1, k);
    r.subtext0            = blendVec4(a.subtext0, b.subtext0, k);
    r.overlay0            = blendVec4(a.overlay0, b.overlay0, k);
    r.accent              = blendVec4(a.accent, b.accent, k);
    r.onAccent            = blendVec4(a.onAccent, b.onAccent, k);
    r.accentContainer     = blendVec4(a.accentContainer, b.accentContainer, k);
    r.onAccentContainer   = blendVec4(a.onAccentContainer, b.onAccentContainer, k);
    r.tertiary            = blendVec4(a.tertiary, b.tertiary, k);
    r.onTertiary          = blendVec4(a.onTertiary, b.onTertiary, k);
    r.tertiaryContainer   = blendVec4(a.tertiaryContainer, b.tertiaryContainer, k);
    r.onTertiaryContainer = blendVec4(a.onTertiaryContainer, b.onTertiaryContainer, k);
    r.green               = blendVec4(a.green, b.green, k);
    r.greenContainer      = blendVec4(a.greenContainer, b.greenContainer, k);
    r.onGreenContainer    = blendVec4(a.onGreenContainer, b.onGreenContainer, k);
    r.yellow              = blendVec4(a.yellow, b.yellow, k);
    r.yellowContainer     = blendVec4(a.yellowContainer, b.yellowContainer, k);
    r.onYellowContainer   = blendVec4(a.onYellowContainer, b.onYellowContainer, k);
    r.red                 = blendVec4(a.red, b.red, k);
    r.redContainer        = blendVec4(a.redContainer, b.redContainer, k);
    r.onRedContainer      = blendVec4(a.onRedContainer, b.onRedContainer, k);
    r.hoverOverlay        = blendVec4(a.hoverOverlay, b.hoverOverlay, k);
    r.pressOverlay        = blendVec4(a.pressOverlay, b.pressOverlay, k);
    return r;
}

// Stable FNV-1a 64-bit hash for deterministic 8-color pastel avatar badges.
inline std::pair<ImVec4, ImVec4> deterministicAvatarPair(
    std::string_view key, const CatppuccinPalette& palette) noexcept
{
    std::uint64_t hash = 14695981039346656037ULL;
    for (unsigned char ch : key) {
        hash ^= static_cast<std::uint64_t>(ch);
        hash *= 1099511628211ULL;
    }
    const auto idx = static_cast<std::size_t>(hash % 8U);
    const auto& def = kAccentPresets[idx];
    const ImVec4 hue = theme_detail::hexColor(palette.dark ? def.mochaRgb : def.latteRgb);
    const ImVec4 bg = theme_detail::blendOverOpaque(hue, palette.base, palette.dark ? 0.18F : 0.15F);
    const ImVec4 fg = theme_detail::deriveOnContainer(hue, palette.dark);
    return {bg, fg};
}

} // namespace mcoverlay::ui

#pragma once
#include "GuiTypography.h"
#include "GuiLayout.h"
#include <array>
#include <cstdint>
#include <unordered_map>

namespace mcoverlay::ui {
struct ControlMotion {
    float hover=0,press=0,value=0,focus=0;
    float ripple=1.F;
    float rippleX=0.F,rippleY=0.F;
    bool initialized=false;
};
// Keep the renderer's public header independent of ImGui implementation types.
// ImGuiID is an unsigned 32-bit value; only the shared view interprets it.
struct ClickGuiDesignState {
    GuiTypography typography;
    bool typographyDirty=false;
    int elementScale=100;
    bool elementScaleDirty=false;
    int category=-1;
    std::array<int,6> rememberedPage{{8,4,0,3,11,13}};
    std::array<float,6> categorySelection{};
    std::unordered_map<std::uint32_t,ControlMotion> controls;
    std::unordered_map<std::uint32_t,float> segmentedPos;
    float pageElapsed=.45F,railElapsed=.35F;
    std::unordered_map<std::uint32_t,float> popupAges;
    bool reducedMotion=false;

    // M3 x Catppuccin appearance state (0=Latte, 1=Warm, 2=Frappe, 3=Mocha)
    int baseFlavor=3;
    int lightFlavor=0;
    int darkFlavor=3;
    int previousFlavor=3;
    float flavorTransition=1.0F;
    // 0=Solid, 1=Dots, 2=Ambient
    int canvasTexture=2;
};
} // namespace mcoverlay::ui

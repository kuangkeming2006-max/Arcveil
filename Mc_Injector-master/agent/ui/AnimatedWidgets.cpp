#include "AnimatedWidgets.h"
#include "GuiDrawPolicy.h"
#include <imgui_internal.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>

namespace mcoverlay::ui {
namespace {
thread_local ClickGuiDesignState* design=nullptr;
thread_local float unit=1.0F;
thread_local CatppuccinPalette activePalette=buildCatppuccinPalette(CatppuccinFlavor::Mocha, 0xCBA6F7U);
thread_local bool hasActivePalette=false;

ImVec2 add(ImVec2 p,float x,float y) noexcept { return {p.x+x,p.y+y}; }
ImVec4 mix(ImVec4 a,ImVec4 b,float t) noexcept {
    const float k=std::clamp(t,0.F,1.F);
    return {a.x+(b.x-a.x)*k,a.y+(b.y-a.y)*k,a.z+(b.z-a.z)*k,a.w+(b.w-a.w)*k};
}
ImVec4 withAlpha(ImVec4 c, float a) noexcept { c.w*=std::clamp(a,0.F,1.F); return c; }
ImU32 color(ImVec4 c) noexcept { return ImGui::GetColorU32(c); }
float outCubic(float t) noexcept {
    const float k=std::clamp(t,0.F,1.F);
    return 1.F-std::pow(1.F-k,3.F);
}
ImVec4 accent() noexcept { return hasActivePalette ? activePalette.accent : ImGui::GetStyleColorVec4(ImGuiCol_CheckMark); }
ImVec4 onAccent() noexcept { return hasActivePalette ? activePalette.onAccent : ImVec4(1,1,1,1); }
ImVec4 accentContainer() noexcept { return hasActivePalette ? activePalette.accentContainer : ImGui::GetStyleColorVec4(ImGuiCol_Header); }
ImVec4 onAccentContainer() noexcept { return hasActivePalette ? activePalette.onAccentContainer : ImGui::GetStyleColorVec4(ImGuiCol_Text); }
ImVec4 surface() noexcept { return hasActivePalette ? activePalette.surface0 : ImGui::GetStyleColorVec4(ImGuiCol_FrameBg); }
ImVec4 inputBg() noexcept { return hasActivePalette ? activePalette.inputBg : ImGui::GetStyleColorVec4(ImGuiCol_FrameBg); }
ImVec4 inputFocus() noexcept { return hasActivePalette ? activePalette.inputFocus : ImGui::GetStyleColorVec4(ImGuiCol_WindowBg); }
ImVec4 divider() noexcept { return hasActivePalette ? activePalette.divider : ImGui::GetStyleColorVec4(ImGuiCol_Border); }
ImVec4 surface2() noexcept { return hasActivePalette ? activePalette.surface2 : ImGui::GetStyleColorVec4(ImGuiCol_Border); }
ImVec4 text() noexcept { return hasActivePalette ? activePalette.text : ImGui::GetStyleColorVec4(ImGuiCol_Text); }
ImVec4 subtext() noexcept { return hasActivePalette ? activePalette.subtext0 : ImGui::GetStyleColorVec4(ImGuiCol_TextDisabled); }
ImVec4 overlay0() noexcept { return hasActivePalette ? activePalette.overlay0 : ImGui::GetStyleColorVec4(ImGuiCol_TextDisabled); }

void labelText(ImDrawList* draw,ImVec2 at,const char* label,ImU32 col) noexcept {
    draw->AddText(at,col,label,ImGui::FindRenderedTextEnd(label));
}
float advance(float from,float to,float rate) noexcept {
    if (!design) return to;
    return design->reducedMotion ? to : approachExponential(from,to,rate,ImGui::GetIO().DeltaTime);
}

// Section 6.1: 0.5px inset rule for anti-aliased rounded borders
void drawInsetRect(ImDrawList* draw, ImVec2 a, ImVec2 b, ImU32 col,
                   float rounding, float thickness) noexcept {
    const float inset = thickness * 0.5F + 0.25F;
    draw->AddRect(add(a, inset, inset), add(b, -inset, -inset), col,
                  std::max(0.F, rounding - inset), 0, thickness);
}

// Crisp progressive vector checkmark with round-capped joints (Section 4.4)
void drawVectorCheckmark(ImDrawList* draw, ImVec2 boxMin, float boxSize,
                         float progress, ImU32 col, float strokeWidth) noexcept {
    const float p = std::clamp(progress, 0.F, 1.F);
    if (p <= 0.01F) return;
    const ImVec2 p0(boxMin.x + boxSize * 0.22F, boxMin.y + boxSize * 0.53F);
    const ImVec2 p1(boxMin.x + boxSize * 0.42F, boxMin.y + boxSize * 0.73F);
    const ImVec2 p2(boxMin.x + boxSize * 0.78F, boxMin.y + boxSize * 0.30F);
    const float radius = strokeWidth * 0.5F;
    if (p <= 0.42F) {
        const float k = p / 0.42F;
        const ImVec2 mid(p0.x + (p1.x - p0.x) * k, p0.y + (p1.y - p0.y) * k);
        draw->AddLine(p0, mid, col, strokeWidth);
        draw->AddCircleFilled(p0, radius, col, 8);
        draw->AddCircleFilled(mid, radius, col, 8);
    } else {
        const float k = (p - 0.42F) / 0.58F;
        const ImVec2 tip(p1.x + (p2.x - p1.x) * k, p1.y + (p2.y - p1.y) * k);
        draw->AddLine(p0, p1, col, strokeWidth);
        draw->AddLine(p1, tip, col, strokeWidth);
        draw->AddCircleFilled(p0, radius, col, 8);
        draw->AddCircleFilled(p1, radius, col, 8);
        draw->AddCircleFilled(tip, radius, col, 8);
    }
}

void drawRipple(ImDrawList* draw, ImVec2 a, ImVec2 b, const ControlMotion& m,
                ImVec4 rippleInk) noexcept {
    if (m.ripple >= 0.995F) return;
    const float eased = outCubic(m.ripple);
    const float fade = (1.F - eased) * 0.16F;
    if (fade <= 0.002F) return;
    const float maxR = std::hypot(b.x - a.x, b.y - a.y) * 0.95F;
    const float r = std::max(4.F * unit, maxR * eased);
    draw->PushClipRect(a, b, true);
    draw->AddCircleFilled({m.rippleX, m.rippleY}, r, color(withAlpha(rippleInk, fade)), 28);
    draw->PopClipRect();
}

void focusRing(ImDrawList* draw,ImVec2 a,ImVec2 b,float focus,float rounding) noexcept {
    if(focus<.001F) return;
    auto c=accent(); c.w=.65F*focus;
    drawInsetRect(draw, a, b, color(c), rounding, 1.5F * unit);
}

enum class ButtonVariant { Surface, Tonal, Danger };

bool renderButton(const char* label, ImVec2 size, ButtonVariant variant) noexcept {
    const auto p=ImGui::GetCursorScreenPos();
    const auto t=ImGui::CalcTextSize(label,nullptr,true);
    if(size.x<=0) size.x=t.x+24*unit;
    if(size.y<=0) size.y=34*unit;
    size.x=std::min(size.x,std::max(1.F,ImGui::GetContentRegionAvail().x));
    const auto id=ImGui::GetID(label);
    const bool changed=ImGui::InvisibleButton(label,size,ImGuiButtonFlags_EnableNav);
    const bool hovered=ImGui::IsItemHovered();
    const bool active=ImGui::IsItemActive();
    auto& m=widgets::motion(id,hovered,active);
    if (ImGui::IsItemActivated()) {
        m.ripple = 0.0F;
        m.rippleX = ImGui::GetIO().MousePos.x;
        m.rippleY = ImGui::GetIO().MousePos.y;
    }
    // Section 5.2: subtle press scale 1.0 -> 0.98 without jumpy vertical bounce
    const float shrinkX = size.x * 0.01F * m.press;
    const float shrinkY = size.y * 0.01F * m.press;
    const ImVec2 a(p.x + shrinkX, p.y + shrinkY);
    const ImVec2 b(p.x + size.x - shrinkX, p.y + size.y - shrinkY);
    const float radius = std::min(10.F * unit, (b.y - a.y) * 0.5F);
    auto* draw=ImGui::GetWindowDrawList();

    ImVec4 bg{};
    ImVec4 fg{};
    ImVec4 borderCol{};
    if (variant == ButtonVariant::Tonal) {
        bg = accentContainer();
        fg = onAccentContainer();
        borderCol = withAlpha(accent(), hasActivePalette && activePalette.dark ? 0.35F : 0.25F);
    } else if (variant == ButtonVariant::Danger) {
        bg = hasActivePalette ? activePalette.redContainer : ImVec4(0.42F, 0.14F, 0.18F, 1.F);
        fg = hasActivePalette ? activePalette.red : ImVec4(1.F, 0.52F, 0.54F, 1.F);
        borderCol = withAlpha(fg, 0.28F);
    } else {
        // Respect caller PushStyleColor(ImGuiCol_Button, ...) for selected states
        bg = ImGui::GetStyleColorVec4(ImGuiCol_Button);
        fg = text();
        borderCol = mix(divider(), surface2(), m.hover * 0.6F);
    }

    draw->AddRectFilled(a, b, color(bg), radius);
    // M3 State Layer (Hover 8%, Press 14%)
    const float stateAlpha = m.hover * 0.08F + m.press * 0.06F;
    if (stateAlpha > 0.002F) {
        draw->AddRectFilled(a, b, color(withAlpha(fg, stateAlpha)), radius);
    }
    drawRipple(draw, a, b, m, fg);
    drawInsetRect(draw, a, b, color(borderCol), radius, std::max(1.F, unit));

    const auto textFlags=draw->Flags;
    draw->Flags |= ImDrawListFlags_TextNoPixelSnap;
    const float fontSize=ImGui::GetFontSize()*std::min(1.F,std::max(1.F,(b.x-a.x)-16*unit)/std::max(1.F,t.x));
    const auto fitted=ImGui::GetFont()->CalcTextSizeA(fontSize,10000,0,label,ImGui::FindRenderedTextEnd(label));
    const ImVec4 clip(a.x+6*unit,a.y,b.x-6*unit,b.y);
    draw->AddText(ImGui::GetFont(),fontSize,add(a,((b.x-a.x)-fitted.x)*.5F,((b.y-a.y)-fitted.y)*.5F),
        color(fg),label,ImGui::FindRenderedTextEnd(label),0,&clip);
    draw->Flags=textFlags;
    focusRing(draw,a,b,m.focus,radius);
    return changed;
}
} // namespace

namespace widgets {
void begin(ClickGuiDesignState& state,float scale) noexcept {
    design=&state;
    unit=scale;
    hasActivePalette=false;
}
void begin(ClickGuiDesignState& state,float scale,const CatppuccinPalette& palette) noexcept {
    design=&state;
    unit=scale;
    activePalette=palette;
    hasActivePalette=true;
}
ControlMotion& motion(ImGuiID id,bool hovered,bool active) noexcept {
    auto& m=design->controls[id];
    const float dt = std::clamp(ImGui::GetIO().DeltaTime, 0.0F, 0.05F);
    // Bidirectional real-time interruptible progress (155ms hover, 115ms press, 160ms focus)
    m.hover=advance(m.hover,hovered?1.F:0.F,19.F);
    m.press=advance(m.press,active?1.F:0.F,26.F);
    const bool focused=ImGui::GetCurrentContext()->NavId==id;
    m.focus=advance(m.focus,focused?1.F:0.F,19.F);
    if (m.ripple < 1.0F) {
        m.ripple = design->reducedMotion ? 1.0F : std::min(1.0F, m.ripple + dt / 0.260F);
    }
    return m;
}
bool Button(const char* label,ImVec2 size) noexcept {
    return renderButton(label, size, ButtonVariant::Surface);
}
bool TonalButton(const char* label,ImVec2 size) noexcept {
    return renderButton(label, size, ButtonVariant::Tonal);
}
bool DangerButton(const char* label,ImVec2 size) noexcept {
    return renderButton(label, size, ButtonVariant::Danger);
}
bool SmallButton(const char* label) noexcept {
    return renderButton(label,{0,28*unit},ButtonVariant::Surface);
}

// Section 4.4: M3CheckBox (18x18, radius 5px, circular hover halo, progressive vector checkmark)
bool Checkbox(const char* label,bool* value) noexcept {
    const auto p=ImGui::GetCursorScreenPos();
    const auto t=ImGui::CalcTextSize(label,nullptr,true);
    const auto id=ImGui::GetID(label);
    const float rowH = std::max(28.F*unit, t.y+8.F*unit);
    const bool changed=ImGui::InvisibleButton(label,{t.x+32*unit,rowH},ImGuiButtonFlags_EnableNav);
    if(changed)*value=!*value;
    auto& m=motion(id,ImGui::IsItemHovered(),ImGui::IsItemActive());
    if(!m.initialized){m.value=*value?1.F:0.F;m.initialized=true;}
    m.value=advance(m.value,*value?1.F:0.F,21.F);
    auto* draw=ImGui::GetWindowDrawList();
    const float boxSize = 18.F * unit;
    const ImVec2 a(p.x + 2.F*unit, p.y + (rowH - boxSize) * 0.5F);
    const ImVec2 b(a.x + boxSize, a.y + boxSize);
    const ImVec2 center((a.x + b.x) * 0.5F, (a.y + b.y) * 0.5F);
    // Circular state halo
    if (m.hover > 0.01F || m.press > 0.01F) {
        const ImVec4 haloInk = *value ? accent() : text();
        draw->AddCircleFilled(center, 15.F*unit,
            color(withAlpha(haloInk, m.hover*0.10F + m.press*0.08F)), 24);
    }
    const float r = 5.F * unit;
    if (m.value > 0.01F) {
        draw->AddRectFilled(a, b, color(withAlpha(accent(), m.value)), r);
    }
    if (m.value < 0.99F) {
        const ImVec4 outline = mix(overlay0(), accent(), m.hover * 0.55F);
        drawInsetRect(draw, a, b, color(withAlpha(outline, 1.F - m.value)), r, 1.5F * unit);
    }
    drawVectorCheckmark(draw, a, boxSize, outCubic(m.value), color(onAccent()), 1.9F * unit);
    labelText(draw, add(p, 30*unit, (rowH - t.y) * 0.5F), label, color(text()));
    focusRing(draw, a, b, m.focus, r);
    return changed;
}

// Section 4.5: Full-pill M3 Segmented Control with smoothly sliding capsule + animated checkmark
bool SegmentedControl(const char* idStr, int* current, const char* const items[],
                      int count, float requestedWidth) noexcept {
    if (count <= 0 || current == nullptr) return false;
    const int clamped = std::clamp(*current, 0, count - 1);
    const float avail = std::max(1.F, ImGui::GetContentRegionAvail().x);
    const float totalWidth = requestedWidth > 0.F ? std::min(requestedWidth, avail) : avail;
    const float height = 32.F * unit;
    const float pad = 2.F * unit;
    const float segWidth = std::max(1.F, (totalWidth - pad * 2.F) / static_cast<float>(count));
    const ImVec2 origin = ImGui::GetCursorScreenPos();
    const ImVec2 outerEnd(origin.x + totalWidth, origin.y + height);
    auto* draw = ImGui::GetWindowDrawList();

    ImGui::PushID(idStr);
    const ImGuiID groupId = ImGui::GetID("##seg_track");
    float& animPos = design->segmentedPos[groupId];
    if (design->controls.find(groupId) == design->controls.end()) {
        design->controls[groupId].initialized = true;
        animPos = static_cast<float>(clamped);
    }
    animPos = advance(animPos, static_cast<float>(clamped), 19.F);

    // Outer pill container
    const float outerRadius = height * 0.5F;
    draw->AddRectFilled(origin, outerEnd, color(surface()), outerRadius);
    drawInsetRect(draw, origin, outerEnd, color(divider()), outerRadius, std::max(1.F, unit));

    // Sliding active capsule
    const ImVec2 pillMin(origin.x + pad + animPos * segWidth, origin.y + pad);
    const ImVec2 pillMax(pillMin.x + segWidth, outerEnd.y - pad);
    const float pillRadius = (pillMax.y - pillMin.y) * 0.5F;
    draw->AddRectFilled(pillMin, pillMax, color(accentContainer()), pillRadius);
    drawInsetRect(draw, pillMin, pillMax,
                  color(withAlpha(accent(), hasActivePalette && activePalette.dark ? 0.42F : 0.30F)),
                  pillRadius, std::max(1.F, unit));

    bool changed = false;
    const auto prevFlags = draw->Flags;
    draw->Flags |= ImDrawListFlags_TextNoPixelSnap;

    for (int i = 0; i < count; ++i) {
        const ImVec2 segMin(origin.x + pad + static_cast<float>(i) * segWidth, origin.y + pad);
        const ImVec2 segMax(segMin.x + segWidth, outerEnd.y - pad);
        ImGui::SetCursorScreenPos(segMin);
        ImGui::PushID(i);
        const ImGuiID itemId = ImGui::GetID("##seg_item");
        if (ImGui::InvisibleButton("##seg_item", {segWidth, segMax.y - segMin.y}, ImGuiButtonFlags_EnableNav)) {
            if (*current != i) {
                *current = i;
                changed = true;
            }
        }
        const bool selected = (*current == i);
        auto& m = motion(itemId, ImGui::IsItemHovered(), ImGui::IsItemActive());
        if (!m.initialized) { m.value = selected ? 1.F : 0.F; m.initialized = true; }
        m.value = advance(m.value, selected ? 1.F : 0.F, 20.F);

        if (!selected && m.hover > 0.01F) {
            draw->AddRectFilled(segMin, segMax, color(withAlpha(text(), m.hover * 0.07F)), pillRadius);
        }

        const char* itemText = items[i] ? items[i] : "";
        const float baseFontSize = ImGui::GetFontSize() * 0.90F;
        const float checkSpace = (14.F * unit) * m.value;
        const float textMaxW = std::max(8.F, segWidth - 12.F * unit - checkSpace);
        const ImVec2 naturalSize = ImGui::GetFont()->CalcTextSizeA(baseFontSize, 10000.F, 0.F, itemText);
        const float fontSize = std::floor(baseFontSize * std::min(1.F, textMaxW / std::max(1.F, naturalSize.x)));
        const ImVec2 measured = ImGui::GetFont()->CalcTextSizeA(fontSize, 10000.F, 0.F, itemText);
        const float contentW = checkSpace + measured.x;
        const float contentStartX = segMin.x + (segWidth - contentW) * 0.5F;

        const ImVec4 labelCol = mix(subtext(), onAccentContainer(), std::max(m.value, m.hover * 0.45F));
        if (m.value > 0.05F) {
            const float checkBox = 11.F * unit;
            drawVectorCheckmark(draw,
                {contentStartX, segMin.y + ((segMax.y - segMin.y) - checkBox) * 0.5F},
                checkBox, outCubic(m.value), color(withAlpha(onAccentContainer(), m.value)), 1.5F * unit);
        }
        const ImVec4 clip(segMin.x + 4.F * unit, segMin.y, segMax.x - 4.F * unit, segMax.y);
        draw->AddText(ImGui::GetFont(), fontSize,
                      {contentStartX + checkSpace, segMin.y + ((segMax.y - segMin.y) - measured.y) * 0.5F},
                      color(labelCol), itemText, nullptr, 0.F, &clip);
        focusRing(draw, segMin, segMax, m.focus, pillRadius);
        ImGui::PopID();
    }

    draw->Flags = prevFlags;
    ImGui::SetCursorScreenPos(origin);
    ImGui::Dummy({totalWidth, height + 2.F * unit});
    ImGui::PopID();
    return changed;
}

bool SliderInt(const char* label,int* value,int minimum,int maximum,const char* format,ImGuiSliderFlags flags) noexcept {
    const auto p=ImGui::GetCursorScreenPos();
    const float w=std::min(ImGui::CalcItemWidth(),std::max(1.F,ImGui::GetContentRegionAvail().x));
    auto* draw=ImGui::GetWindowDrawList();
    char display[64];std::snprintf(display,sizeof(display),format,*value);
    const auto valueSize=ImGui::CalcTextSize(display);
    const float labelWidth=std::max(40*unit,w-valueSize.x-28*unit);
    const char* labelEnd=ImGui::FindRenderedTextEnd(label);
    const float labelHeight=ImGui::GetFont()->CalcTextSizeA(
        ImGui::GetFontSize(),10000,labelWidth,label,labelEnd).y;
    const float barOffset=std::max(20*unit,labelHeight)+6*unit;
    const float barHeight=ImGui::GetFontSize()+8*unit;
    draw->AddText(ImGui::GetFont(),ImGui::GetFontSize(),p,color(text()),label,labelEnd,labelWidth);
    // Compact tonal badge for current value (Section 3.1: radius 5px)
    const ImVec2 pillMin(p.x + w - valueSize.x - 14*unit, p.y - 2*unit);
    const ImVec2 pillMax(p.x + w, p.y + ImGui::GetFontSize() + 2*unit);
    draw->AddRectFilled(pillMin, pillMax, color(accentContainer()), 5*unit);
    draw->AddText(add(p, w - valueSize.x - 7*unit, 0), color(onAccentContainer()), display);

    ImGui::SetCursorScreenPos(add(p,0,barOffset));
    ImGui::SetNextItemWidth(w);
    ImGui::PushStyleVar(ImGuiStyleVar_FramePadding,{0,4*unit});
    for(auto c:{ImGuiCol_FrameBg,ImGuiCol_FrameBgHovered,ImGuiCol_FrameBgActive,
                ImGuiCol_SliderGrab,ImGuiCol_SliderGrabActive,ImGuiCol_Text})
        ImGui::PushStyleColor(c,{0,0,0,0});
    ImGui::PushID(label);
    const auto id=ImGui::GetID("##value");
    const bool changed=ImGui::SliderInt("##value",value,minimum,maximum,"",flags);
    const bool hovered=ImGui::IsItemHovered(),active=ImGui::IsItemActive();
    ImGui::PopID();ImGui::PopStyleColor(6);ImGui::PopStyleVar();
    auto& m=motion(id,hovered,active);
    const float ratio=maximum>minimum?float(*value-minimum)/float(maximum-minimum):0;
    if(!m.initialized){m.value=ratio;m.initialized=true;}
    m.value=advance(m.value,std::clamp(ratio,0.F,1.F),active?42:20);
    const float y=p.y+barOffset+barHeight*.5F;
    const float r=(6.0F+m.hover*1.2F+m.press*0.8F)*unit;
    const float x=p.x+7*unit+m.value*std::max(0.F,w-14*unit);
    const auto a=ImVec2(p.x,y-2.5F*unit), b=ImVec2(p.x+w,y+2.5F*unit);
    draw->AddRectFilled(a,b,color(mix(surface(),accent(),m.hover*.08F)),2.5F*unit);
    draw->AddRectFilled(a,{x,b.y},color(accent()),2.5F*unit);
    // State halo instead of harsh black drop shadow
    if (m.hover > 0.01F || m.press > 0.01F) {
        draw->AddCircleFilled({x,y}, 13*unit,
            color(withAlpha(accent(), m.hover*0.14F + m.press*0.10F)), 28);
    }
    draw->AddCircleFilled({x,y}, r, color(accent()), 28);
    draw->AddCircleFilled({x,y}, r*0.48F, color(onAccent()), 24);
    focusRing(draw,add(p,-unit,barOffset),add(p,w,barOffset+barHeight),m.focus,6*unit);
    ImGui::SetCursorScreenPos(p);ImGui::Dummy({w,barOffset+barHeight+6*unit});
    return changed;
}

bool BeginCombo(const char* label,const char* preview,ImGuiComboFlags flags) noexcept {
    const std::string hiddenLabel=std::string("###")+label;
    const float requestedWidth=ImGui::CalcItemWidth();
    const char* labelEnd=ImGui::FindRenderedTextEnd(label);
    if(labelEnd!=label) ImGui::TextWrapped("%.*s",static_cast<int>(labelEnd-label),label);
    const auto id=ImGui::GetID(hiddenLabel.c_str());
    const auto p=ImGui::GetCursorScreenPos();
    const float width=std::min(requestedWidth,std::max(1.F,ImGui::GetContentRegionAvail().x));
    const float height=ImGui::GetFontSize()+16*unit;
    const auto end=add(p,width,height);
    auto* draw=ImGui::GetWindowDrawList();
    const bool hovered=ImGui::IsMouseHoveringRect(p,end);
    const auto fieldInput=inputBg();
    const auto fieldFocus=inputFocus();
    const auto fieldText=text();
    const auto fieldAccent=accent();
    const auto popupSurface=hasActivePalette ? activePalette.mantle : mix(fieldInput, fieldText, 0.04F);
    ImGui::SetNextItemWidth(width);
    ImGui::PushStyleVar(ImGuiStyleVar_FramePadding,{12*unit,8*unit});
    ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding,10*unit);
    ImGui::PushStyleVar(ImGuiStyleVar_PopupRounding,12*unit);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding,{6*unit,6*unit});
    ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing,{0,4*unit});
    ImGui::PushStyleColor(ImGuiCol_FrameBg,{0,0,0,0});
    ImGui::PushStyleColor(ImGuiCol_FrameBgHovered,{0,0,0,0});
    ImGui::PushStyleColor(ImGuiCol_PopupBg,popupSurface);
    ImGui::PushStyleColor(ImGuiCol_Border,divider());
    const bool open=ImGui::BeginCombo(hiddenLabel.c_str(),nullptr,
        (flags & ~ImGuiComboFlags_NoPreview) | ImGuiComboFlags_NoArrowButton | ImGuiComboFlags_CustomPreview);
    ImGui::PopStyleColor(4);ImGui::PopStyleVar(5);
    auto& m=motion(id,hovered,open);
    const ImVec4 bg = mix(mix(fieldInput, surface(), m.hover * 0.45F), fieldFocus, m.press);
    draw->AddRectFilled(p,end,color(bg),10*unit);
    const ImVec4 border=mix(mix(divider(), surface2(), m.hover), fieldAccent, m.press);
    drawInsetRect(draw, p, end, color(border), 10*unit, (1.0F + 0.5F * m.press) * unit);
    const ImVec4 textClip(p.x+12*unit,p.y,end.x-34*unit,end.y);
    draw->AddText(ImGui::GetFont(),ImGui::GetFontSize(),add(p,12*unit,8*unit),
        color(fieldText),preview?preview:"Choose",nullptr,0,&textClip);
    // Rotating chevron (0 deg -> 180 deg bidirectional)
    const ImVec2 centre(end.x-19*unit,p.y+height*.5F);
    const float angle=m.press*3.14159265F;
    const auto point=[&](float x,float y) {
        return ImVec2(centre.x+(x*std::cos(angle)-y*std::sin(angle))*unit,
                      centre.y+(x*std::sin(angle)+y*std::cos(angle))*unit);
    };
    const ImU32 chevCol = color(mix(subtext(), fieldAccent, m.press));
    draw->AddLine(point(-4,-2),point(0,2),chevCol,1.6F*unit);
    draw->AddLine(point(0,2),point(4,-2),chevCol,1.6F*unit);
    focusRing(draw,p,end,m.focus,10*unit);
    if(open) configureGuiDrawList(ImGui::GetWindowDrawList());
    return open;
}

bool Selectable(const char* label,bool selected,ImGuiSelectableFlags flags,ImVec2 size) noexcept {
    const auto p=ImGui::GetCursorScreenPos();
    const auto id=ImGui::GetID(label);
    if(size.x<=0)size.x=std::max(1.F,ImGui::GetContentRegionAvail().x);
    if(size.y<=0)size.y=ImGui::GetFontSize()+16*unit;
    for(auto index:{ImGuiCol_Header,ImGuiCol_HeaderHovered,ImGuiCol_HeaderActive,ImGuiCol_Text})
        ImGui::PushStyleColor(index,{0,0,0,0});
    const bool pressed=ImGui::Selectable(label,selected,flags,size);
    const bool hovered=ImGui::IsItemHovered(),active=ImGui::IsItemActive();
    ImGui::PopStyleColor(4);
    auto& m=motion(id,hovered,active);
    auto* draw=ImGui::GetWindowDrawList();
    const auto a=add(p,2*unit,0),b=add(p,size.x-2*unit,size.y);
    if (selected) {
        draw->AddRectFilled(a,b,color(accentContainer()),8*unit);
    }
    if (m.hover > 0.01F) {
        draw->AddRectFilled(a,b,color(withAlpha(selected ? accent() : text(), m.hover * 0.08F)),8*unit);
    }
    const ImVec4 clip(a.x+10*unit,a.y,b.x-28*unit,b.y);
    draw->AddText(ImGui::GetFont(),ImGui::GetFontSize(),add(a,10*unit,(size.y-ImGui::GetFontSize())*.5F),
        color(selected?onAccentContainer():text()),label,ImGui::FindRenderedTextEnd(label),0,&clip);
    if(selected) {
        const float box = 12.F * unit;
        drawVectorCheckmark(draw, {b.x - 20.F*unit, a.y + (size.y - box)*0.5F},
                            box, 1.0F, color(onAccentContainer()), 1.6F * unit);
    }
    focusRing(draw,a,b,m.focus,8*unit);
    return pressed;
}

bool Combo(const char* label,int* current,const char* const items[],int count,int height) noexcept {
    const int visibleRows=height>0?height:std::min(count,8);
    ImGui::SetNextWindowSizeConstraints({0,0},{10000.F,
        visibleRows*(ImGui::GetFontSize()+21*unit)+14*unit});
    bool changed=false;
    if(BeginCombo(label,*current>=0&&*current<count?items[*current]:"Choose")) {
        for(int i=0;i<count;++i) {
            ImGui::PushID(i);
            if(Selectable(items[i],i==*current)){*current=i;changed=true;}
            if(i==*current)ImGui::SetItemDefaultFocus();
            ImGui::PopID();
        }
        ImGui::EndCombo();
    }
    return changed;
}

bool ColorEdit3(const char* label,float c[3],ImGuiColorEditFlags flags) noexcept {
    const auto id=ImGui::GetID(label);
    auto& m=design->controls[id];
    ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding,8*unit);
    ImGui::PushStyleVar(ImGuiStyleVar_FramePadding,{8*unit,6*unit});
    ImGui::PushStyleColor(ImGuiCol_FrameBg,inputBg());
    ImGui::PushStyleColor(ImGuiCol_FrameBgHovered,mix(inputBg(),accent(),m.hover*.10F));
    const bool changed=ImGui::ColorEdit3(label,c,flags);
    motion(id,ImGui::IsItemHovered(),ImGui::IsItemActive());
    ImGui::PopStyleColor(2);ImGui::PopStyleVar(2);
    return changed;
}

// Section 4.3: 3-state InputText (idle inputBg + 1px divider -> hover surface2 -> focus inputFocus + 1.5px accent)
bool InputText(const char* label,char* buffer,std::size_t length,ImGuiInputTextFlags flags) noexcept {
    const auto id=ImGui::GetID(label);
    auto& m=design->controls[id];
    const ImVec4 bg = mix(mix(inputBg(), surface(), m.hover * 0.4F), inputFocus(), m.press);
    const ImVec4 border = mix(mix(divider(), surface2(), m.hover), accent(), m.press);
    ImGui::PushStyleVar(ImGuiStyleVar_FrameRounding, 10*unit);
    ImGui::PushStyleVar(ImGuiStyleVar_FrameBorderSize, (1.0F + 0.5F * m.press) * unit);
    ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, {10*unit, 7*unit});
    ImGui::PushStyleColor(ImGuiCol_FrameBg, bg);
    ImGui::PushStyleColor(ImGuiCol_Border, border);
    const bool changed=ImGui::InputText(label,buffer,length,flags);
    motion(id,ImGui::IsItemHovered(),ImGui::IsItemActive());
    ImGui::PopStyleColor(2);
    ImGui::PopStyleVar(3);
    return changed;
}

void animatePopups() noexcept {
    for(auto* window:ImGui::GetCurrentContext()->Windows) {
        if(!window->Active || !(window->Flags&ImGuiWindowFlags_Popup))continue;
        auto& age=design->popupAges[window->ID];
        age=window->Appearing?0.F:std::min(.18F,age+ImGui::GetIO().DeltaTime);
        const float t=design->reducedMotion?1.F:std::clamp(age/.18F,0.F,1.F);
        const float alpha=outCubic(t);
        constexpr ImU32 mask=ImU32(255)<<IM_COL32_A_SHIFT;
        for(auto& vertex:window->DrawList->VtxBuffer) {
            const auto value=unsigned(std::round(float((vertex.col>>IM_COL32_A_SHIFT)&255)*alpha));
            vertex.col=(vertex.col&~mask)|(ImU32(value)<<IM_COL32_A_SHIFT);
        }
    }
}
} // namespace widgets

// Section 4.4: M3Switch (44x24 full pill track, thumb grows 14->18px with inner vector checkmark)
bool animatedToggle(const char* label,bool& value,float& animation,float scale) noexcept {
    unit=scale;
    const auto p=ImGui::GetCursorScreenPos();
    const bool master=std::strcmp(label,"Enabled")==0 || std::strcmp(label,"##Enabled")==0;
    const bool hasLabel=ImGui::FindRenderedTextEnd(label)!=label;
    const float trackW = 44.F * unit;
    const float trackH = 24.F * unit;
    const float w=master?(hasLabel?142.F:64.F)*unit:std::max(1.F,ImGui::GetContentRegionAvail().x);
    const float inset=master?8.F*unit:12.F*unit;
    const float labelWidth=std::max(1.F,w-trackW-inset*2-14*unit);
    const float labelHeight=hasLabel?ImGui::GetFont()->CalcTextSizeA(
        ImGui::GetFontSize(),10000,labelWidth,label,ImGui::FindRenderedTextEnd(label)).y:0;
    const float h=std::max(40.F*unit,labelHeight+16*unit);
    const auto id=ImGui::GetID(label);
    const bool changed=ImGui::InvisibleButton(label,{w,h},ImGuiButtonFlags_EnableNav);
    if(changed)value=!value;
    auto& m=widgets::motion(id,ImGui::IsItemHovered(),ImGui::IsItemActive());
    if (ImGui::IsItemActivated()) {
        m.ripple = 0.0F;
        m.rippleX = ImGui::GetIO().MousePos.x;
        m.rippleY = ImGui::GetIO().MousePos.y;
    }
    if(!m.initialized){m.value=value?1.F:0.F;m.initialized=true;}
    m.value=advance(m.value,value?1.F:0.F,20.F);
    animation=m.value;
    const float t=outCubic(m.value);
    auto* draw=ImGui::GetWindowDrawList();

    // Subtle M3 hover row surface (radius 10px)
    if (m.hover > 0.01F || m.press > 0.01F) {
        draw->AddRectFilled(p, add(p, w, h),
            color(withAlpha(text(), m.hover * 0.045F + m.press * 0.035F)), 10*unit);
    }
    drawRipple(draw, p, add(p, w, h), m, accent());

    const ImVec4 labelClip(p.x+inset,p.y,p.x+w-inset-trackW-12*unit,p.y+h);
    if(hasLabel) draw->AddText(ImGui::GetFont(),ImGui::GetFontSize(),
        add(p,inset,(h-labelHeight)*.5F),color(text()),label,
        ImGui::FindRenderedTextEnd(label),labelWidth,&labelClip);

    const ImVec2 track=add(p, w - inset - trackW, (h - trackH) * 0.5F);
    const ImVec2 end=add(track, trackW, trackH);
    const float trackR = trackH * 0.5F;
    const ImVec4 trackBg = mix(surface(), accent(), t);
    draw->AddRectFilled(track, end, color(trackBg), trackR);
    if (m.hover > 0.01F) {
        draw->AddRectFilled(track, end,
            color(withAlpha(value ? onAccent() : text(), m.hover * 0.08F)), trackR);
    }
    if (t < 0.99F) {
        const ImVec4 outline = mix(overlay0(), accent(), m.hover * 0.45F);
        drawInsetRect(draw, track, end, color(withAlpha(outline, 1.F - t)), trackR, 1.5F * unit);
    }

    // Thumb: slides smoothly and expands 14px -> 18px with inner vector checkmark
    const float thumbDiameter = (14.F + 4.F * t + 1.5F * m.press) * unit;
    const float thumbRadius = thumbDiameter * 0.5F;
    const float knobX = track.x + 12.F * unit + (trackW - 24.F * unit) * t;
    const float knobY = track.y + trackH * 0.5F;
    if (m.hover > 0.01F || m.press > 0.01F) {
        draw->AddCircleFilled({knobX, knobY}, 15.F * unit,
            color(withAlpha(value ? accent() : text(), m.hover * 0.10F + m.press * 0.08F)), 24);
    }
    const ImVec4 knobCol = mix(subtext(), onAccent(), t);
    draw->AddCircleFilled({knobX, knobY}, thumbRadius, color(knobCol), 28);
    if (t > 0.18F) {
        const float checkP = std::clamp((t - 0.18F) / 0.82F, 0.F, 1.F);
        const float checkBox = thumbDiameter * 0.72F;
        drawVectorCheckmark(draw, {knobX - checkBox * 0.5F, knobY - checkBox * 0.5F},
                            checkBox, checkP, color(withAlpha(accent(), checkP)), 1.55F * unit);
    }
    focusRing(draw, track, end, m.focus, trackR);
    return changed;
}
} // namespace mcoverlay::ui

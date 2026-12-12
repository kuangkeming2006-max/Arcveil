#include "../agent/bindings/SafeWalkPolicy.h"
#include "../agent/UiPreferences.h"
#include "../src/ApiKeyFormat.h"
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>

int main()
{
    int failures = 0, checks = 0;
    const auto check = [&](bool ok, const char* message) {
        ++checks;
        if (!ok) { ++failures; std::printf("FAIL: %s\n", message); }
    };
    using namespace mcoverlay;
    check(unpackUiPreferences(0x43U).blur == 65, "old config retains default blur");
    for (int blur : {0, 25, 65, 100}) for (int x : {0, 128, 255}) for (int y : {0, 128, 255}) {
        auto bits = packUiPreferences({blur, x, y});
        auto p = unpackUiPreferences(bits | 0xffU);
        check(p.blur == blur && p.imeX == x && p.imeY == y, "preferences exact roundtrip incl high unsigned bit");
        check((bits & 0xffU) == 0, "new preferences never overwrite feature flags");
    }
    check(normalizeHypixelApiKey(QString(1024, 'x')).size() == 1024,
          "personal key opaque >256 bytes accepted");
    check(normalizeHypixelApiKey("  test_token.a-b_c  ") == "test_token.a-b_c", "credential not rewritten");
    check(normalizeHypixelApiKey("a\r\nAPI-Key: bad").isEmpty(), "reject header injection");
    check(normalizeHypixelApiKey(QString(8193, 'x')).isEmpty(), "bounded credential input");
    check(normalizeHypixelApiKey(QString::fromUtf8("错误key")).isEmpty(), "reject accidental Unicode paste");

    const auto source = [&](const char* file) {
        std::ifstream input(std::string(MC_TEST_PROJECT_SOURCE_DIR)+
            "/agent/bindings/"+file,std::ios::binary);
        check(input.good(), file);
        return std::string((std::istreambuf_iterator<char>(input)),{});
    };
    const auto function = [&](const std::string& text, const char* name) {
        const auto begin=text.find(std::string("GameBindings::")+name+"(");
        const auto end=begin==std::string::npos ? std::string::npos : text.find("\n}",begin);
        check(begin!=std::string::npos&&end!=std::string::npos,name);
        return begin==std::string::npos||end==std::string::npos
            ? std::string{} : text.substr(begin,end+2-begin);
    };
    const auto logicalSource=source("GameBindingsLogical.cpp");
    const auto gameplaySource=source("GameBindingsGameplay.cpp");
    const auto hotbarSource=source("GameBindingsHotbar.cpp");
    const auto movementSource=source("GameBindingsMovement.cpp");
    const auto snapshotSource=source("GameBindingsSnapshot.cpp");
    auto bindingSource=function(logicalSource,"executeLogicalInteraction");
    const std::size_t interaction=bindingSource.find(
        "GameBindings::executeLogicalInteraction");
    const std::size_t swing=bindingSource.find(
        "CallVoidMethod(player,c->swingItem)",interaction);
    const std::size_t attack=bindingSource.find(
        "CallVoidMethod(controller,c->attackEntity,player,target)",interaction);
    check(interaction!=std::string::npos&&swing!=std::string::npos&&
          attack!=std::string::npos&&swing<attack,
          "synthetic attack transaction preserves vanilla swing-before-attack order");
    const auto validate=bindingSource.find("physics_ray_stale",interaction);
    check(validate!=std::string::npos&&validate<swing,
          "PRE physics revalidation precedes swing and attack");
    const auto executionForce=bindingSource.find("if(command.targetFilter==aim::AimTargetFilter::Force) {");
    const auto executionNormal=bindingSource.find("} else {",executionForce);
    const auto executionGeometry=bindingSource.find("silent::Vec3 eye{}",executionNormal);
    const auto executionHealth=bindingSource.find("CallFloatMethod(target,c->getHealth)");
    check(executionForce!=std::string::npos&&executionNormal!=std::string::npos&&
          executionGeometry!=std::string::npos&&executionHealth>executionNormal&&
          executionHealth<executionGeometry&&
          bindingSource.substr(executionForce,executionNormal-executionForce).find(
              "aim::validateForcePlayerEntity(env,world,player,target,")!=std::string::npos&&
          bindingSource.substr(executionForce,executionNormal-executionForce).find("getHealth")==std::string::npos,
          "execution uses frozen command policy: Force verifies real player identity without health; Normal retains health gate");
    check(bindingSource.find("physics_ray_occluded",executionGeometry)<swing&&
          bindingSource.find("readCombatEye(env,player,eye)",executionGeometry)<swing&&
          bindingSource.find("readCombatBounds(env,target,bounds)",executionGeometry)<swing,
          "Force execution still validates combat eye, AABB, committed ray and block occlusion before attack");
    const auto publicationBody=function(logicalSource,"refreshAttackAtPublication");
    const auto publicationForce=publicationBody.find("if(pending.targetFilter==aim::AimTargetFilter::Force) {");
    const auto publicationNormal=publicationBody.find("if(pending.targetFilter!=aim::AimTargetFilter::Force&&c->getHealth) {");
    const auto publicationHealth=publicationBody.find("CallFloatMethod(target,c->getHealth)");
    const auto publicationGeometry=publicationBody.find("silent::Vec3 eye{}",publicationHealth);
    check(publicationForce!=std::string::npos&&publicationNormal!=std::string::npos&&
          publicationHealth>publicationNormal&&publicationHealth<publicationGeometry&&
          publicationBody.substr(publicationForce,publicationNormal-publicationForce).find(
              "aim::validateForcePlayerEntity(env,world,player,target,")!=std::string::npos&&
          publicationBody.substr(publicationForce,publicationNormal-publicationForce).find("getHealth")==std::string::npos,
          "publication uses frozen pending policy and never calls target health in Force");
    check(publicationBody.find("outside_preaim_range",publicationGeometry)!=std::string::npos&&
          publicationBody.find("RayTraceCoordinator::intersect",publicationGeometry)!=std::string::npos&&
          publicationBody.find("traceLogicalBlock",publicationGeometry)!=std::string::npos,
          "publication preserves range, true AABB, committed ray and block trace validation for both policies");
    bindingSource=function(gameplaySource,"updateGameplay");
    const auto preparation=bindingSource.find("std::array<silent::TargetCandidate");
    const auto schedule=bindingSource.find("m_logicalController.updateAttackClock",preparation);
    const auto bind=bindingSource.find("m_logicalController.advance(logicalInput",preparation);
    const auto geometry=bindingSource.substr(preparation,bind-preparation);
    check(schedule!=std::string::npos&&schedule<bind,
          "new attack intent binds in the same preparation frame");
    check(geometry.find("renderX")==std::string::npos&&
          geometry.find("entityRenderTick")==std::string::npos&&
          geometry.find("readCombatEye")!=std::string::npos&&
          geometry.find("readCombatBounds")!=std::string::npos,
          "combat preparation never uses interpolated render geometry");
    const auto selectionForce=geometry.find("if(targetFilter==aim::AimTargetFilter::Force&&lookupReady) {");
    const auto selectionGeometry=geometry.find("const bool boundsReady=",selectionForce);
    check(selectionForce!=std::string::npos&&selectionGeometry!=std::string::npos&&
          geometry.substr(selectionForce,selectionGeometry-selectionForce).find(
              "aim::validateForcePlayerEntity(env,world,player,liveTarget,")!=std::string::npos&&
          geometry.substr(selectionForce,selectionGeometry-selectionForce).find("getHealth")==std::string::npos,
          "Force candidate live lookup uses exact player validation without a health getter");
    check(bindingSource.find("if(targetFilter!=aim::AimTargetFilter::Force&&cache->livingClass&&cache->getHealth&&")!=std::string::npos,
          "Force diagnostic fallback cannot invoke a throwing target health getter");

    const auto scaffold=bindingSource.find("const jint previousSlot=env->GetIntField");
    const auto place=bindingSource.find("cache->onPlayerRightClick, player",scaffold);
    const auto restoreSlot=bindingSource.find("cache->currentItem,previousSlot",place);
    const auto syncSlot=bindingSource.find("cache->syncCurrentPlayItem",restoreSlot);
    const auto accepted=bindingSource.find("if (accepted == JNI_TRUE)",place);
    const auto preSync=bindingSource.find("cache->syncCurrentPlayItem",scaffold);
    check(scaffold<preSync&&preSync<place,
        "scaffold publishes block slot before the placement call");
    check(scaffold!=std::string::npos&&scaffold<place&&place<restoreSlot&&
        restoreSlot<syncSlot&&syncSlot<accepted,
        "scaffold restores and synchronizes original slot before both success and rejection exits");
    check(bindingSource.find("m_smartHotbarKeyDown")==std::string::npos&&
        bindingSource.find("consumeSmartHotbarPress")!=std::string::npos,
        "smart hotbar uses actual consumed key binding events, never render polling");
    const auto resolver=function(source("GameBindingsResolve.cpp"),"resolveProfile");
    const auto armor=resolver.find("bool armorCapability");
    const auto itemRefs=resolver.find("if (!itemClassRefsPublished)");
    const auto itemRefsEnd=resolver.find("\n    }",itemRefs);
    for(const std::string field:{"getItem","getIdFromItem","stackSize"}) {
        const auto lookup=resolver.find("lookupRequired(env, candidate."+field+",");
        const auto clear=resolver.find("candidate."+field+" = nullptr;");
        check(lookup<armor&&armor<itemRefs&&itemRefs<clear&&clear<itemRefsEnd&&
              resolver.rfind("candidate."+field+" = nullptr;")==clear,
              "shared item lookups and their cleanup are independent of optional armor");
    }
    const auto hotbarCapability=bindingSource.find("const bool smartHotbarCapability=");
    const auto capabilityEnd=bindingSource.find(';',hotbarCapability);
    check(resolver.find("placementCapability&&itemIdReady")!=std::string::npos&&
          bindingSource.find("cache->itemClass",hotbarCapability)<capabilityEnd&&
          bindingSource.find("cache->getIdFromItem",hotbarCapability)<capabilityEnd,
          "Smart Hotbar requires a resolved and published item ID lookup");
    check(bindingSource.find("cache->stackSize&&cache->rightClickMouse")!=std::string::npos&&
          bindingSource.find("cache->stackSize",hotbarCapability)>capabilityEnd,
          "a missing count disables refill independently of key selection");
    check(function(hotbarSource,"consumeSmartHotbarPress").find("windowClick")==std::string::npos,
        "hotbar key hook cannot send inventory clicks");
    check(function(hotbarSource,"onItemUse").find("windowClick")==std::string::npos,
        "right-click refill hook only enqueues and cannot create PacketOrderE");
    const auto hotbarBody=function(hotbarSource,"processSmartHotbarRequests");
    check(hotbarBody.find("if(actionHeld")!=std::string::npos&&
          hotbarBody.find("m_refillQueuedPacketSerial")!=std::string::npos,
        "inventory transfers retain action release and post-use movement checks");
    check(hotbarBody.find("if(source>=9)")<hotbarBody.find("if(actionHeld")&&
          hotbarBody.find("if(hotbarKeyPhase) {requeue();return false;}")<hotbarBody.find("windowClick")&&
          hotbarBody.find("if(source>=9&&!env->ExceptionCheck()) env->CallVoidMethod(controller,c->syncCurrentPlayItem)")!=std::string::npos&&
          function(hotbarSource,"consumeSmartHotbarPress").find("processSmartHotbarRequests(env,minecraft,true)")!=std::string::npos,
        "hotbar key phase selects locally with vanilla sync; only inventory transfers wait/send");
    check(hotbarBody.find("HotbarPausePhase::AwaitNeutralPacket")!=std::string::npos&&
          hotbarBody.find("setHotbarMovementPaused(env,player)")!=std::string::npos&&
          hotbarBody.find("std::hypot(velocityX,velocityZ)")==std::string::npos,
        "inventory transfer waits for neutral packet, not residual horizontal velocity");
    check(hotbarBody.find("if(refill&&current!=destination) return false;")<
              hotbarBody.find("hotbar::selectRefillSource"),
        "manual selection supersedes stale auto-refill before choosing a source");
    const auto packetBody=function(logicalSource,"serializeLogicalPacket");
    check(packetBody.find("IsInstanceOf(packet,c->positionPacketClass)")!=std::string::npos&&
          packetBody.find("IsInstanceOf(packet,c->positionLookPacketClass)")!=std::string::npos&&
          packetBody.find("if(original==silent::PacketKind::Unknown) return packet;")!=std::string::npos,
        "packet rewrite preserves position for adapted C04/C06 subclasses and passes unknown payloads");
    check(function(movementSource,"syncSprintOwner").find("leftHeld&&m_logicalController.active()")!=std::string::npos,
        "sprint adaptation needs an active lock, not merely held attack");
    const auto headingBody=function(movementSource,"beginLogicalHeading");
    check(headingBody.find("setSprinting,JNI_FALSE")!=std::string::npos&&
          headingBody.find("c->getAIMoveSpeed")!=std::string::npos&&
          headingBody.find("setSprinting,JNI_FALSE")<headingBody.find("c->getAIMoveSpeed"),
        "heading PRE clears sprint before vanilla movement speed is observed");
    check(function(movementSource,"beginLogicalMovement").find(
              "CallVoidMethod(entity,c->setSprinting")==std::string::npos,
        "moveFlying never applies a late sprint-speed patch");
    check(bindingSource.find("aim::targetCandidateEligible(targetFilter,entity")!=std::string::npos&&
        function(snapshotSource,"sample").find("IsInstanceOf(entity,cache->playerClass)")!=std::string::npos,
        "offline combat recognizes player class without online TAB membership");
    bindingSource=function(logicalSource,"consumeLogicalInteraction");
    const auto pre=bindingSource.find("m_logicalController.beginInteractionPre");
    const auto refresh=bindingSource.find("refreshAttackAtPublication(env)",pre);
    const auto dispatch=bindingSource.find("m_logicalController.clickAtInteractionPre",pre);
    check(pre<refresh&&refresh<dispatch,
        "PRE refresh happens before consuming the attack intent");
    std::ifstream tsfFile(std::string(MC_TEST_PROJECT_SOURCE_DIR)+"/agent/tsf_candidates.cpp");
    const std::string tsf((std::istreambuf_iterator<char>(tsfFile)),{});
    std::ifstream tsfHeaderFile(std::string(MC_TEST_PROJECT_SOURCE_DIR)+"/agent/tsf_candidates.h");
    const std::string tsfHeader((std::istreambuf_iterator<char>(tsfHeaderFile)),{});
    check(tsfHeader.find("struct CandidateListElement : ITfUIElement")!=std::string::npos&&
          tsfHeader.find("virtual HRESULT STDMETHODCALLTYPE GetDescription")==std::string::npos,
        "candidate COM declaration preserves SDK inherited slots exactly once");
    const auto update=tsf.find("HRESULT TsfCandidates::UpdateUIElement");
    const auto end=tsf.find("HRESULT TsfCandidates::EndUIElement",update);
    check(tsf.substr(update,end-update).find("read(id)")!=std::string::npos&&
          tsf.substr(update,end-update).find("PostMessageW")==std::string::npos&&
          tsfHeader.find("m_pendingId")==std::string::npos,
        "TIP update reads only its live ID; no deferred ID is retained");
    check(tsf.find("restoreHiddenOnWindowThread();")!=std::string::npos&&
          tsf.find("if(m_transitioning) m_transitioning=false;")!=std::string::npos,
        "layout reset restores native UI and deferred settle cannot wait forever for Begin");

    std::ifstream imeFile(std::string(MC_TEST_PROJECT_SOURCE_DIR)+"/agent/overlay_renderer_input.cpp");
    const std::string ime((std::istreambuf_iterator<char>(imeFile)),{});
    check(ime.find("if(action==ImeMessageAction::QueryCandidates||")!=std::string::npos&&
          ime.find("?static_cast<DWORD>(lParam):0U")!=std::string::npos&&
          ime.find("imeCandidateRefreshMessage")==std::string::npos,
        "IMM composition queries list zero and candidate notifications are never posted for later");
    const auto begin=tsf.find("HRESULT TsfCandidates::BeginUIElement");
    check(tsf.substr(begin,update-begin).find("m_transitioning=false")!=std::string::npos&&
          tsf.substr(update,end-update).find("m_transitioning=false")<
              tsf.substr(update,end-update).find("read(id)"),
        "both live TSF callbacks supersede deferred layout transition");

    // Box collision oracle: one 1x1 cube under a standard 0.6m player body.
    // Sweep all four cardinal directions and both positive/negative corners.
    for (int sx : {-1, 0, 1}) for (int sz : {-1, 0, 1}) {
        if (sx == 0 && sz == 0) continue;
        double previousTrigger = -1;
        for (int sensitivity : {0, 25, 50, 75, 100}) {
            double trigger = 2;
            for (int step = 0; step <= 1400; ++step) {
                const double distance = step * 0.001;
                const double cx = 0.5 + sx * distance, cz = 0.5 + sz * distance;
                const auto supported = [&](double dx, double dz, double inset) {
                    return cx + dx + 0.3 - inset > 0 && cx + dx - 0.3 + inset < 1 &&
                           cz + dz + 0.3 - inset > 0 && cz + dz - 0.3 + inset < 1;
                };
                if (safewalk::needsSneak(sensitivity, sx * 0.09, sz * 0.09,
                                         sx * 0.7, sz * 0.7, supported)) { trigger = distance; break; }
            }
            check(trigger >= previousTrigger - 0.001, "higher sensitivity triggers later, not earlier");
            check(trigger < 0.8, "all sensitivities guard before physical body leaves support");
            previousTrigger = trigger;
        }
    }
    check(safewalk::predictedMotion(0.2, 0) == 0.2, "released-key inertia remains in prediction");
    check(safewalk::predictedMotion(0.16, 1) > 0.25, "next tick input acceleration is included");
    std::printf("%d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}

#include "../src/OverlayManager.h"
#include "../src/OverlayManagerCodec.internal.h"
#include "../src/ProcessScanner.h"
#include <QCoreApplication>
#include <QLocalSocket>
#include <QSettings>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QEventLoop>
#include <QUuid>
#include <cstdio>

struct ControllerResponsivenessTests {
    static bool legacyHotbarChecks() {
        using overlay_detail::smartHotbarConfigFromSetting;
        // The same v2 DWORD is returned as Int on Windows and may be UInt
        // or decimal text in other QSettings backends.
        const QByteArray expected = "v3:1879048193:1:2:3:4:5:0:0:0:0";
        for (const QVariant& value : {QVariant(-268389981), QVariant(4026577315U),
                                      QVariant(QStringLiteral("4026577315"))}) {
            if (smartHotbarConfigFromSetting(value) != expected) {
                std::puts("FAIL v2 settings lost hotbar priorities or flags"); return false;
            }
        }
        if (smartHotbarConfigFromSetting(257) != "v3:1:0:0:0:2:0:0:0:0:0" ||
            smartHotbarConfigFromSetting(QByteArray("-268389981")) != "0" ||
            smartHotbarConfigFromSetting(QVariant::fromValue(4294967297ULL)) != "0" ||
            smartHotbarConfigFromSetting(2147483663U) != "0") {
            std::puts("FAIL legacy hotbar validation"); return false;
        }
        OverlayManager manager;
        if (!manager.saveConfig("Legacy hotbar")) return false;
        QSettings settings;
        settings.setValue("ConfigProfiles/Legacy hotbar/features/smartHotbarConfig", -268389981);
        settings.sync();
        if (!manager.applyConfig("Legacy hotbar") || manager.m_smartHotbarConfig != expected) {
            std::puts("FAIL named v2 hotbar profile migration"); return false;
        }
        manager.flushFeatureSettings();
        OverlayManager restored;
        if (restored.m_smartHotbarConfig != expected) {
            std::puts("FAIL migrated hotbar reload"); return false;
        }
        manager.removeConfig("Legacy hotbar");
        return true;
    }
    static bool targetFilterChecks() {
        OverlayManager filter;
        if (filter.aimTargetFilter() != 0 ||
            filter.property("aimTargetFilter").toInt() != 0) {
            std::puts("FAIL missing target filter defaults to Normal"); return false;
        }
        int changes = 0;
        QObject::connect(&filter, &OverlayManager::featureSettingsChanged,
                         [&] { ++changes; });
        filter.processAgentLine("AIM_TARGET_FILTER_CHANGED 1");
        if (filter.aimTargetFilter() != 0 || changes != 0) {
            std::puts("FAIL unauthenticated target filter accepted"); return false;
        }
        filter.m_authenticated = true;
        filter.processAgentLine("AIM_TARGET_FILTER_CHANGED 1");
        if (filter.aimTargetFilter() != 1 || changes != 1) {
            std::puts("FAIL Force target filter IPC change"); return false;
        }
        for (const char *invalid : {"AIM_TARGET_FILTER_CHANGED", "AIM_TARGET_FILTER_CHANGED -1",
             "AIM_TARGET_FILTER_CHANGED 2", "AIM_TARGET_FILTER_CHANGED +1",
             "AIM_TARGET_FILTER_CHANGED 01", "AIM_TARGET_FILTER_CHANGED 1 extra",
             "AIM_TARGET_FILTER_CHANGED Normal", "AIM_TARGET_FILTER_CHANGED 1.0"})
            filter.processAgentLine(invalid);
        filter.setAimTargetFilter(-1);
        filter.setAimTargetFilter(2);
        filter.processAgentLine("AIM_TARGET_FILTER_CHANGED 1");
        filter.processAgentLine("AIM_TARGET_FILTER_APPLIED 0");
        if (filter.aimTargetFilter() != 1 || changes != 1) {
            std::puts("FAIL invalid target filter or APPLIED overwrote settings"); return false;
        }
        filter.flushFeatureSettings();
        {
            OverlayManager restored;
            if (restored.aimTargetFilter() != 1) {
                std::puts("FAIL Force target filter persistence"); return false;
            }
        }
        if (!filter.saveConfig("Force target profile")) return false;
        filter.setAimTargetFilter(0);
        if (!filter.applyConfig("Force target profile") || filter.aimTargetFilter() != 1) {
            std::puts("FAIL named target filter profile restore"); return false;
        }
        // A saved pre-extension profile must select Normal even after Force.
        {
            QSettings settings;
            settings.remove("ConfigProfiles/Force target profile/features/aimTargetFilter");
            settings.sync();
        }
        if (!filter.applyConfig("Force target profile") || filter.aimTargetFilter() != 0) {
            std::puts("FAIL legacy named profile retained Force"); return false;
        }
        for (const QVariant &invalid : {QVariant(-1), QVariant(2), QVariant("invalid")}) {
            QSettings settings;
            settings.setValue("features/aimTargetFilter", invalid); settings.sync();
            filter.loadFeatureSettings();
            if (filter.aimTargetFilter() != 0) {
                std::puts("FAIL invalid stored target filter enabled Force"); return false;
            }
        }
        // Exercise the production outgoing snapshot through a real local pipe.
        QLocalServer server;
        if (!server.listen("ArcveilTargetFilter-" + QUuid::createUuid().toString(QUuid::WithoutBraces)))
            return false;
        filter.m_agentSocket = new QLocalSocket(&filter);
        filter.m_agentSocket->connectToServer(server.serverName());
        if (!filter.m_agentSocket->waitForConnected(1000) || !server.waitForNewConnection(1000))
            return false;
        QLocalSocket *peer = server.nextPendingConnection();
        if (!peer) return false;
        for (int value : {0, 1}) {
            // Consume the preceding snapshot before requesting the next value.
            // A pipe read can contain only part of the multi-command snapshot.
            peer->readAll();
            filter.setProperty("aimTargetFilter", value);
            // Also covers initial/readiness resync when the value is unchanged.
            filter.sendFeatureSnapshot();
            const QByteArray expected = "AIM_TARGET_FILTER " + QByteArray::number(value) + '\n';
            QByteArray outgoing;
            QElapsedTimer receiptClock; receiptClock.start();
            while (!outgoing.contains(expected) && receiptClock.elapsed() < 1500) {
                QCoreApplication::processEvents(QEventLoop::AllEvents, 5);
                filter.m_agentSocket->flush();
                outgoing += peer->readAll();
                if (!outgoing.contains(expected)) peer->waitForReadyRead(20);
            }
            if (!outgoing.contains(expected)) {
                std::printf("FAIL independent target filter snapshot missing value=%d bytes=%lld\n",
                            value, static_cast<long long>(outgoing.size()));
                return false;
            }
        }
        filter.setAimTargetFilter(0);
        filter.flushFeatureSettings();
        filter.removeConfig("Force target profile");
        filter.m_authenticated = false;
        delete filter.m_agentSocket; filter.m_agentSocket = nullptr;
        return true;
    }
    static bool run() {
        if (!targetFilterChecks() || !legacyHotbarChecks()) return false;
        // Renderer readiness alone must never authorize a verified mapping.
        {
            OverlayManager guarded;
            auto owner = std::make_shared<AttachTransaction>();
            owner->pid = quint32(QCoreApplication::applicationPid());
            owner->processStart = MappingService::processStartFor(owner->pid);
            owner->state = AttachTransaction::State::LoadingAgent;
            guarded.m_transaction = owner; guarded.m_targetPid = owner->pid;
            guarded.m_agentTransactionId = owner->transactionId;
            guarded.m_authenticated = true;
            guarded.setState(OverlayManager::State::WaitingForAgent);
            int diagnostics = 0;
            QJsonObject lastDiagnostic;
            QObject::connect(&guarded, &OverlayManager::agentGameplayDiagnostic,
                [&](const QJsonObject &value) { ++diagnostics; lastDiagnostic = value; });
            guarded.m_authenticated = false;
            guarded.processAgentLine("SCAFFOLD_CONFIG_APPLIED 1 1");
            guarded.processAgentLine("SMART_HOTBAR_APPLIED 2147483649");
            if (diagnostics != 0) { std::puts("FAIL unauthenticated gameplay diagnostic"); return false; }
            guarded.m_authenticated = true;
            const auto previousScaffold = guarded.m_scaffoldEnabled;
            const auto previousHotbar = guarded.m_smartHotbarConfig;
            guarded.processAgentLine("SCAFFOLD_CONFIG_APPLIED 1 1");
            guarded.processAgentLine("SMART_HOTBAR_APPLIED 2147483649");
            if (diagnostics != 2 || lastDiagnostic.value("packed").toInteger() != 2147483649LL ||
                guarded.m_scaffoldEnabled != previousScaffold || guarded.m_smartHotbarConfig != previousHotbar ||
                guarded.state() != OverlayManager::State::WaitingForAgent || guarded.m_runtimeBindingsReady) {
                std::puts("FAIL configuration receipt became settings or Ready authority"); return false;
            }
            guarded.processAgentLine("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 25 15 0 7 9 2 1 3 1 0");
            if (diagnostics != 3 || lastDiagnostic.value("bindingMask").toInt() != 15 ||
                lastDiagnostic.value("missingBindings").toInt(-1) != 0 ||
                lastDiagnostic.value("hotbarCallbacks").toString() != "2" ||
                lastDiagnostic.value("scaffoldAccepted").toString() != "1" || guarded.m_runtimeBindingsReady ||
                guarded.state() != OverlayManager::State::WaitingForAgent) {
                std::puts("FAIL runtime diagnostic conflated hook/action data or Ready"); return false;
            }
            for (const auto &invalid : {
                QByteArray("SCAFFOLD_CONFIG_APPLIED 2 1"), QByteArray("SCAFFOLD_CONFIG_APPLIED 1 1 extra"),
                QByteArray("SMART_HOTBAR_APPLIED 4294967296"), QByteArray("SMART_HOTBAR_APPLIED 2147483663"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 2 1 5000 7 25 15 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 0 5000 7 25 15 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 8 25 15 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 64 15 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 25 4294967296 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 25 15 256 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 +1 5000 7 25 15 0 7 9 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 25 15 0 7 -1 2 1 3 1 0"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 1 5000 7 25 15 0 7 9 2 1 3 1 256"),
                QByteArray("GAMEPLAY_DIAGNOSTIC 1 ") + QByteArray(1100, '1')})
                guarded.processAgentLine(invalid);
            if (diagnostics != 3) { std::puts("FAIL malformed gameplay diagnostic accepted"); return false; }
            // uint64 counters survive the JSON diagnostic signal without double rounding.
            guarded.processAgentLine("GAMEPLAY_DIAGNOSTIC 1 2 5001 0 0 12 255 0 18446744073709551615 0 0 0 0 1");
            if (diagnostics != 4 || lastDiagnostic.value("missingBindings").toInt() != 255 ||
                lastDiagnostic.value("updateCalls").toString() != "18446744073709551615") {
                std::puts("FAIL gameplay uint64 diagnostic rounded"); return false;
            }
            const auto currentAgentOwner = guarded.m_agentTransactionId;
            guarded.m_agentTransactionId = "old-owner";
            guarded.processAgentLine("SCAFFOLD_CONFIG_APPLIED 1 1");
            guarded.m_agentTransactionId = currentAgentOwner;
            if (diagnostics != 4 || lastDiagnostic.value("transactionId").toString() != owner->transactionId ||
                lastDiagnostic.value("pid").toInteger() != owner->pid) {
                std::puts("FAIL stale-owner gameplay diagnostic"); return false;
            }
            guarded.processAgentLine("RENDERER_READY OpenGL");
            if (guarded.state() == OverlayManager::State::Active || guarded.statusMessage().contains("is active")) {
                std::puts("FAIL renderer authorized an unbound mapping"); return false;
            }
            guarded.processAgentLine("BINDING_READY 15 120 300");
            if (guarded.state() != OverlayManager::State::Active) {
                std::puts("FAIL exact binding plus renderer did not become Active"); return false;
            }
            guarded.m_runtimeBindingsReady = false;
            guarded.setState(OverlayManager::State::WaitingForAgent);
            guarded.processAgentLine("BINDING_READY 0 0 0");
            if (guarded.state() != OverlayManager::State::Error) {
                std::puts("FAIL malformed binding receipt accepted"); return false;
            }
        }
        // v3 changes roundtrip through settings without becoming readiness authority.
        {
            OverlayManager hotbar;
            hotbar.m_authenticated=true;
            const QByteArray token="v3:1879048193:2166:66:0:0:0:0:0:0:0";
            hotbar.processAgentLine("SMART_HOTBAR_CHANGED "+token);
            if(hotbar.m_smartHotbarConfig!=token) {std::puts("FAIL v3 hotbar change");return false;}
            hotbar.flushFeatureSettings();
            OverlayManager restored;
            if(restored.m_smartHotbarConfig!=token) {std::puts("FAIL persisted v3 priorities");return false;}
            hotbar.processAgentLine("SMART_HOTBAR_CHANGED v3:0:17:0:0:0:0:0:0:0:0");
            if(hotbar.m_smartHotbarConfig!=token) {std::puts("FAIL duplicate category accepted");return false;}
        }
        OverlayManager manager;
        manager.m_transaction = std::make_shared<AttachTransaction>();
        const QByteArray attachDisabled =
            "Exception in thread \"main\" java.lang.InternalError: "
            "Remote thread failed for unknown reason (100)";
        if (!OverlayManager::isRecoverableJvmAttachFailure(1, attachDisabled)
            || !OverlayManager::isRecoverableJvmAttachFailure(10, {})
            || !OverlayManager::isRecoverableJvmAttachFailure(12, {})
            || !OverlayManager::isRecoverableJvmAttachFailure(13, {})
            || OverlayManager::isRecoverableJvmAttachFailure(
                1, "Remote thread failed for unknown reason (103)")) {
            std::puts("FAIL Windows Attach recovery classification");
            return false;
        }
        // F: old MappingService result cannot load an Agent for a replacement owner.
        manager.m_transaction->pid = 111;
        manager.m_targetPid = 111;
        manager.m_transaction->state = AttachTransaction::State::MappingVerified;
        manager.setState(OverlayManager::State::Validating);
        emit manager.m_mappingService.readyForTransaction("old-transaction", "ignored", "ignored");
        if (manager.state() != OverlayManager::State::Validating || manager.m_server.isListening() ||
            manager.m_attachProcess.state() != QProcess::NotRunning) {
            std::puts("FAIL F: late ready started Agent"); return false;
        }
        manager.m_transaction->invalidate();
        emit manager.m_mappingService.readyForTransaction(manager.transactionId(), "ignored", "ignored");
        if (manager.m_server.isListening()) { std::puts("FAIL E: cancelled owner started Agent"); return false; }
        manager.m_transaction = std::make_shared<AttachTransaction>();
        manager.m_targetPid = 0;
        manager.setState(OverlayManager::State::Detached);
        // I: browsing selection has no session capability and cannot detach Active.
        {
            ProcessScanner browser;
            browser.m_processes = {{111, "javaw.exe", {}, "A", 0, 0}, {222, "javaw.exe", {}, "B", 0, 0}};
            manager.m_transaction->pid = 111;
            manager.m_transaction->state = AttachTransaction::State::Active;
            manager.m_targetPid = 111;
            manager.setState(OverlayManager::State::Active);
            const auto id = manager.transactionId();
            browser.selectProcess(111); browser.selectProcess(222); browser.selectProcess(0);
            if (!manager.attached() || manager.targetPid() != 111 || manager.transactionId() != id) {
                std::puts("FAIL I: scanner selection changed active session"); return false;
            }
            manager.m_targetPid = 0;
            manager.setState(OverlayManager::State::Detached);
        }
        manager.m_agentSocket = new QLocalSocket(&manager);
        manager.m_authenticated = true;
        int delivered = 0;
        QObject::connect(&manager, &OverlayManager::interactiveChanged, [&] { ++delivered; });
        for (int i=0; i<2000; ++i)
            manager.m_agentReadBuffer += (i%2 == 0 ? "STATE_CHANGED 1 1\n" : "STATE_CHANGED 1 0\n");
        bool heartbeat = false;
        QTimer::singleShot(0, &manager, [&] { heartbeat = true; });
        manager.readAgentMessages();
        if (delivered <= 0 || delivered > 64 || manager.m_agentReadBuffer.isEmpty()) return false;
        QElapsedTimer clock; clock.start();
        while (delivered < 2000 && clock.elapsed() < 4000)
            QCoreApplication::processEvents(QEventLoop::AllEvents, 5);
        if (!heartbeat || delivered != 2000 || !manager.m_agentReadBuffer.isEmpty()) return false;
        // A split line must survive a turn without a newline, then complete once.
        manager.m_agentReadBuffer = "STATE_CHANGED 1 ";
        manager.readAgentMessages();
        if (manager.m_agentReadBuffer.isEmpty()) return false;
        manager.m_agentReadBuffer += "1\n";
        manager.readAgentMessages();
        if (delivered != 2001) return false;
        int previousActions = 0, nextActions = 0, toggleActions = 0;
        QObject::connect(&manager, &OverlayManager::mediaPreviousRequested,
                         [&] { ++previousActions; });
        QObject::connect(&manager, &OverlayManager::mediaNextRequested,
                         [&] { ++nextActions; });
        QObject::connect(&manager, &OverlayManager::mediaToggleRequested,
                         [&] { ++toggleActions; });
        manager.processAgentLine("MEDIA_ACTION PREVIOUS");
        manager.processAgentLine("MEDIA_ACTION NEXT");
        manager.processAgentLine("MEDIA_ACTION TOGGLE");
        manager.processAgentLine("MEDIA_ACTION NONE");
        if (previousActions != 1 || nextActions != 1 || toggleActions != 1) {
            std::puts("FAIL media action dispatch"); return false;
        }
        manager.processAgentLine(
            "MEDIA_SETTINGS_CHANGED 1 70 79 35 34 1118481 -1 -1 88 2");
        {
            QSettings mediaSettings;
            mediaSettings.beginGroup(QStringLiteral("MediaOverlay"));
            const int migratedScale = mediaSettings.value(
                QStringLiteral("scalePercent"), -1).toInt();
            mediaSettings.endGroup();
            if (migratedScale != 68) {
                std::puts("FAIL legacy media scale migration"); return false;
            }
        }
        int blacklistScale = 0;
        QString blacklistColor;
        QObject::connect(&manager, &OverlayManager::blacklistSettingsChanged,
            [&](bool, bool, bool, bool, bool, int, int scale,
                const QString &color) {
                blacklistScale = scale;
                blacklistColor = color;
            });
        manager.processAgentLine(
            "BLACKLIST_SETTINGS_CHANGED 1 1 1 1 0 82 145 1122867");
        if (blacklistScale != 145 || blacklistColor != QStringLiteral("#112233")) {
            std::puts("FAIL blacklist content scale protocol"); return false;
        }
        const QByteArray payload = " 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 0 1 1 0 0 0 0 1 0 1 1 0 10 32 164 78 9 76 100 -1 -1 0 16777215 0 1644065 0 100 88 1052946 8543720 1 48 1 8543720 100 120 55 -5 119 100 45 35 8316927 -1 -1 100 0 0 0 1 0 100 16751933 0 16 90 100 100 96 67 2 4 500 100";
        manager.processAgentLine("FEATURE_STATE_CHANGED_V2" + payload);
        if (!manager.aimLockOnMode()) return false;
        QList<QByteArray> v3Fields=payload.trimmed().split(' ');
        v3Fields.insert(68,QByteArray::number(0x1A400U));
        manager.processAgentLine("FEATURE_STATE_CHANGED_V3 "+v3Fields.join(' '));
        if(manager.m_featureHotkeysPackedC!=0x1A400U ||
           !manager.textGuiModules().contains(QStringLiteral("FreeLook"))) {
            std::puts("FAIL FreeLook v3 feature protocol"); return false;
        }
        // Separate optional flags cannot reinterpret the old packed protocol.
        if (manager.aimSilentLock() || !manager.aimScannerEnabled()) { std::puts("FAIL optional aim defaults"); return false; }
        manager.processAgentLine("AIM_OPTIONS_CHANGED 7");
        if (!manager.aimSilentLock() || !manager.aimScannerEnabled() || !manager.bedBreakerEnabled()) {
            std::puts("FAIL optional aim command"); return false;
        }
        // v42 assigns bit 30 to the independent Silent Control adaptation.
        manager.processAgentLine("AIM_OPTIONS_CHANGED 2013265927");
        if(!manager.m_silentFileDebug || !manager.m_silentChatDebug ||
           !manager.m_aimSequentialTargets || !manager.m_silentControlAdaptation) return false;
        manager.processAgentLine("AIM_ATTACK_CPS_CHANGED 17");
        manager.processAgentLine("AIM_ATTACK_CPS_CHANGED 0");
        manager.processAgentLine("AIM_ATTACK_CPS_CHANGED 21");
        manager.processAgentLine("AIM_ATTACK_CPS_CHANGED 9 extra");
        if(manager.aimAttackCps()!=17) {
            std::puts("FAIL fixed CPS protocol validation"); return false;
        }
        for (const char* invalid : {"AIM_OPTIONS_CHANGED -1", "AIM_OPTIONS_CHANGED 2147483648",
             "AIM_OPTIONS_CHANGED 2 extra", "AIM_OPTIONS_CHANGED nope"})
            manager.processAgentLine(invalid);
        if (!manager.aimSilentLock() || !manager.aimScannerEnabled() || !manager.bedBreakerEnabled()) {
            std::puts("FAIL optional aim invalid-input guard"); return false;
        }
        manager.setAimScannerEnabled(false);
        // Production intentionally debounces disk writes off the input path.
        QElapsedTimer persistenceClock; persistenceClock.start();
        while(manager.m_featureSettingsStoreTimer.isActive() && persistenceClock.elapsed()<1500)
            QCoreApplication::processEvents(QEventLoop::AllEvents,5);
        if(manager.m_featureSettingsStoreTimer.isActive()) return false;
        {
            OverlayManager restored;
            if (!restored.aimSilentLock() || restored.aimScannerEnabled() ||
                !restored.m_silentFileDebug || !restored.m_silentChatDebug ||
                !restored.m_silentControlAdaptation||restored.aimAttackCps()!=17) {
                std::puts("FAIL optional aim persistence"); return false; }
        }
        manager.setMenuHotkey(119);
        manager.setGuiScaleIndex(3);
        manager.setGuiFontSize(21);
        manager.setGuiFontWeight(700);
        manager.setGuiElementScale(125);
        manager.setClickGuiWidthPercent(40);
        manager.setClickGuiHeightPercent(40);
        while(manager.m_featureSettingsStoreTimer.isActive() && persistenceClock.elapsed()<3000)
            QCoreApplication::processEvents(QEventLoop::AllEvents,5);
        if(manager.m_featureSettingsStoreTimer.isActive() ||
           !manager.saveConfig(QStringLiteral("Input profile"))) {
            std::puts("FAIL input config save"); return false;
        }
        manager.setMenuHotkey(120);
        manager.setGuiScaleIndex(0);
        manager.setGuiFontSize(14);
        manager.setGuiFontWeight(400);
        manager.setGuiElementScale(60);
        manager.setClickGuiWidthPercent(100);
        manager.setClickGuiHeightPercent(100);
        if(!manager.applyConfig(QStringLiteral("Input profile")) ||
           manager.menuHotkey()!=119 || manager.guiScaleIndex()!=3 ||
           manager.guiFontSize()!=21 || manager.guiFontWeight()!=700 ||
           manager.guiElementScale()!=125 || manager.clickGuiWidthPercent()!=40 ||
           manager.clickGuiHeightPercent()!=40) {
            std::puts("FAIL input config restore"); return false;
        }
        manager.processAgentLine("GUI_TYPOGRAPHY_CHANGED 25 600");
        manager.processAgentLine("GUI_TYPOGRAPHY_CHANGED 18 500");
        manager.processAgentLine("GUI_TYPOGRAPHY_CHANGED 18 400 extra");
        if(manager.guiFontSize()!=21 || manager.guiFontWeight()!=700) {
            std::puts("FAIL invalid typography accepted");return false;
        }
        manager.processAgentLine("GUI_TYPOGRAPHY_CHANGED 20 600");
        if(manager.guiFontSize()!=20 || manager.guiFontWeight()!=600) {
            std::puts("FAIL native typography echo");return false;
        }
        int elementNotifications=0;
        QObject::connect(&manager,&OverlayManager::guiElementScaleChanged,[&]{++elementNotifications;});
        for(const char* invalid:{"GUI_ELEMENT_SCALE_CHANGED 59","GUI_ELEMENT_SCALE_CHANGED 151",
            "GUI_ELEMENT_SCALE_CHANGED nope","GUI_ELEMENT_SCALE_CHANGED 120 extra"})
            manager.processAgentLine(invalid);
        if(manager.guiElementScale()!=125 || elementNotifications!=0) {
            std::puts("FAIL invalid element scale accepted");return false;
        }
        manager.processAgentLine("GUI_ELEMENT_SCALE_CHANGED 120");
        manager.processAgentLine("GUI_ELEMENT_SCALE_CHANGED 120");
        if(manager.guiElementScale()!=120 || manager.guiScaleIndex()!=3 ||
            manager.guiFontSize()!=20 || elementNotifications!=1) {
            std::puts("FAIL independent element scale echo");return false;
        }
        manager.setGuiElementScale(0);
        if(manager.guiElementScale()!=60) return false;
        manager.setGuiElementScale(999);
        if(manager.guiElementScale()!=150) return false;
        manager.setGuiElementScale(120);
        manager.flushFeatureSettings();
        {
            OverlayManager restored;
            if(restored.guiElementScale()!=120 || restored.clickGuiWidthPercent()!=40 ||
                restored.clickGuiHeightPercent()!=40) {
                std::puts("FAIL GUI layout persistence");return false;
            }
        }
        // V3 payload positions are unchanged: 78/79 include the message token.
        auto layoutFields=v3Fields;
        layoutFields[77]="40";layoutFields[78]="40";
        manager.processAgentLine("FEATURE_STATE_CHANGED_V3 "+layoutFields.join(' '));
        if(manager.clickGuiWidthPercent()!=40 || manager.clickGuiHeightPercent()!=40) {
            std::puts("FAIL 40 percent layout echo");return false;
        }
        layoutFields[77]="39";layoutFields[78]="100";
        manager.processAgentLine("FEATURE_STATE_CHANGED_V3 "+layoutFields.join(' '));
        if(manager.clickGuiWidthPercent()!=40 || manager.clickGuiHeightPercent()!=40) {
            std::puts("FAIL invalid layout echo accepted");return false;
        }
        // Optional statistics failures may update status, but must keep the
        // authenticated transport and resident Agent session alive.
        manager.processAgentLine("ERROR BAD_HYPIXEL_RESULT invalid-payload");
        if(!manager.m_authenticated || !manager.m_agentSocket ||
           manager.errorCode()==QStringLiteral("BAD_HYPIXEL_RESULT")) {
            std::puts("FAIL Hypixel error detached session"); return false;
        }
        manager.setAimSilentLock(false);
        manager.setAimScannerEnabled(true);
        manager.processAgentLine("FEATURE_STATE_CHANGED" + payload);
        if (manager.aimLockOnMode()) return false; // Old slowdown is never Lock On.
        manager.processAgentLine("FEATURE_STATE_CHANGED_V2" + payload);
        if (!manager.aimLockOnMode()) return false;
        // A stale continuation after transport teardown is harmless.
        manager.m_authenticated = false;
        manager.m_agentReadBuffer.clear();
        delete manager.m_agentSocket; manager.m_agentSocket = nullptr;
        manager.readAgentMessages();
        return true;
    }
};
int main(int argc,char** argv) {
    QCoreApplication app(argc,argv);
    QStandardPaths::setTestModeEnabled(true);
    QTemporaryDir preferences;
    if (!preferences.isValid()) return 1;
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat,QSettings::UserScope,preferences.path());
    QCoreApplication::setOrganizationName("OverlayRegression");
    QCoreApplication::setApplicationName("Responsiveness");
    if (!ControllerResponsivenessTests::run()) { std::puts("FAIL IPC bounded delivery"); return 1; }
    ProcessScanner scanner;
    scanner.refreshOnce();
    if (!scanner.refreshing()) return 1; // Completion must be posted, never inline.
    bool heartbeat=false;
    QTimer::singleShot(0,&scanner,[&] { heartbeat=true; });
    QElapsedTimer clock; clock.start();
    while (scanner.refreshing() && clock.elapsed()<5000)
        QCoreApplication::processEvents(QEventLoop::AllEvents,5);
    if (!heartbeat || scanner.refreshing()) { std::puts("FAIL async scanner"); return 1; }
    int polls=0, heartbeats=0;
    QObject::connect(&scanner,&ProcessScanner::lastRefreshChanged,[&] { ++polls; });
    QTimer pulse; pulse.setInterval(20);
    QObject::connect(&pulse,&QTimer::timeout,[&] { ++heartbeats; }); pulse.start();
    scanner.refresh(); clock.restart();
    while (scanner.refreshing() && clock.elapsed()<8000)
        QCoreApplication::processEvents(QEventLoop::AllEvents,5);
    if(scanner.refreshing() || clock.elapsed()<5000 || polls<5 || heartbeats<100 ||
       scanner.scanProgress()<0.99) { std::puts("FAIL five-second progressive scan"); return 1; }
    std::printf("Five-second scan: %lld ms, %d polls, %d UI heartbeats\n",clock.elapsed(),polls,heartbeats);
    std::puts("Controller responsiveness: bounded IPC, split lines, versioned mode, teardown and async scan passed.");
    return 0;
}

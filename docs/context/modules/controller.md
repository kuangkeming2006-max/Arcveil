# controller

返回 [INDEX](../INDEX.md)；跨界先查 [DEPENDENCIES](../DEPENDENCIES.md)。`P/` = `Mc_Injector-master/`。

## 边界与最小入口

运行在控制器进程，构建目标 `MinecraftOverlayManager`，输出 Arcveil。
负责进程模型、加载/分离会话、管道服务端、设置持久化、网络/皮肤/黑名单/系统媒体服务，以及把这些服务注册给 QML。
不拥有目标 JVM 的 JNI 对象或 OpenGL 资源。

先读 [OverlayManager.h](../../../Mc_Injector-master/src/OverlayManager.h)、
[ProcessScanner.h](../../../Mc_Injector-master/src/ProcessScanner.h)；
服务连线只读 [main.cpp](../../../Mc_Injector-master/src/main.cpp) 的服务初始化/注册区域。
启动问题另读 StartupLoader.h、ApplicationLifecycle.h。

## 文件职责

| 文件族 | 职责 / 对外契约 |
| --- | --- |
| OverlayManager | QObject 会话状态机；attach/detach；feature/config；QLocalServer/socket；协议消息与属性/信号适配 |
| ProcessScanner | QAbstractListModel、扫描结果、selectedPid、refreshing、scanProgress；异步扫描 |
| StartupLoader / ApplicationLifecycle | splash/main 加载、startupReady、退出与记录 |
| AppSettings / ApiKeyStore | UI 设置、API key 保存与配置变化通知 |
| ThemeManager | QML 单例 Theme，读取 AppSettings 的主题、强调色、背景纹理及界面缩放，提供颜色、尺寸和窗口标题栏同步 |
| HypixelApiClient / PlayerStatsService | 手工玩家查询与发现玩家队列查询；网络结果交给 OverlayManager |
| BlacklistService | 黑名单持久化、身份观测、与 Agent 同步 |
| SkinProfileService / SkinCuboidGeometry / SkinImage | 皮肤数据与 Qt Quick3D 几何/图像处理 |
| HotkeyCaptureService | Qt/native 事件过滤的一次性按键捕获 |
| MediaSessionService / media-helper | 媒体状态、频谱、上一首/下一首/播放切换 |

## Qt/QML 和服务调用

`main.cpp` 注册 `McOverlay 1.0` 的 ProcessScanner、OverlayManager、HotkeyCapture、HypixelApi、ApiKeys、AppSettings、Theme、SkinProfile、Blacklist；
SkinCuboidGeometry 为可实例化 QML 类型。Lifecycle 是 context property，PlayerStatsService 与 MediaSessionService 不在该 singleton 注册列表中。

典型链：QML attachToProcess → OverlayManager 启动 helper → HELLO 验证 → WaitingForOpenGL/Active 通知 UI。
Agent PLAYER_FOUND → playerFound → PlayerStatsService.enqueuePlayer → statsReady → publishPlayerStats → STATS。
Agent 黑名单动作 → blacklist* 信号 → BlacklistService → commandReady → sendBlacklistCommand。
这些服务由 composition root 的 signal/slot 连接，不是 OverlayManager include 每个网络服务实现。

## OverlayManager 实现文件导航（2026-09-26 已拆分）

目录 `P/src/`；QObject 类、Q_PROPERTY、signals/slots、测试 friend 均不变。

| 文件 | 职责 |
| --- | --- |
| OverlayManager.cpp | 构造/析构、会话 attach/detach、失败/状态、监控、关闭 transport |
| OverlayManagerProcess.cpp | 路径/JVM/进程检查、native loader fallback、ScopedHandle/window helper |
| OverlayManagerSettings.cpp | 所有 feature setters、完整 BOOL_SETTER 宏族、textGuiModules |
| OverlayManagerConfig.cpp | 配置与 QSettings load/store/flush；唯一 validConfigName 实现 |
| OverlayManagerTransport.cpp | accept/read/write、读取预算与 queued continuation |
| OverlayManagerProtocol.cpp | processAgentLine、快照/绑定/缩放/床重扫命令 |
| OverlayManagerServices.cpp | Hypixel、stats、blacklist、media 编码发送 |
| OverlayManagerGameState.cpp | resetGameState/refreshGameStateFreshness |
| OverlayManagerCodec.internal.h/.cpp | overlay_detail 的颜色、UTF-8、协议 token、Hotbar 校验；头同时声明供构造函数使用的配置名校验 |

主程序与 ControllerResponsivenessTests 同时编译全部实现；OverlayManager.h 仍由 AUTOMOC 处理。

## 生命周期约束

保留 QObject 线程亲和性和 signal 次数/顺序；不能把异步 detach/attach 改为阻塞等待。
readAgentMessages 有每轮消息数/字节数/时间预算和后续调度，避免 Qt 事件循环被大量 telemetry 占满。
GAME_STATE 有会话序列及 stale 判断；重连不能延用旧会话认证状态。
feature 属性、持久化字段与 Agent feature 位/位置字段是重复表示，改一边时必须按 IPC 文档核对另一边。

guiFontSize/guiFontWeight Qt 属性共用 guiTypographyChanged；features QSettings 和配置
档案保存两值。sendGuiTypographySnapshot 在会话初始同步、应用配置、属性编辑时发送；
GUI_TYPOGRAPHY_CHANGED 验证字号/字重后保存并通知 QML。共享校验仅依赖
agent/ui/GuiTypography.h 的纯值策略，不引入 renderer、ImGui 或 JNI。

guiElementScale Qt 属性及 guiElementScaleChanged 信号暴露独立 GUI 元素缩放；
QSettings 和配置档案保存 60–150%（默认 100%）。sendGuiElementScaleSnapshot 在
初始同步、应用配置和属性编辑时发送 GUI_ELEMENT_SCALE；接收 CHANGED 消息时严格
校验字段数和范围后保存。GuiLayout.h 提供纯值校验。窗口宽高的持久化及协议范围为 40–150%。

现有 include 例外是 OverlayManagerCodec.internal.cpp → SmartHotbarPolicy.h 的 decode / encode 纯值接口；控制器不读取 BindingCache 或调用 JNI。

## 测试与按需下钻

- `McOverlayControllerResponsivenessTests` 直接编译 OverlayManager 文件族、ProcessScanner.cpp；保持 friend 和新增 cpp 列表同步。
- `McOverlayHotkeyCaptureTests`；`MC_OVERLAY_UI_TESTS=ON` 的 controller smoke。
- 工具/Agent 三种 smoke 是启动链邻接验证，脚本不使用生产 OverlayManager 实现全部控制流程。
- 全设置/协议版本 round-trip 是覆盖缺口，不宣称已测试。
- 普通 UI 任务停在 QObject public 声明；只有消息/生命周期变更才读对应 cpp 区段。网络 API、密钥存储和辅助加载器内部不自动纳入上下文。


2026-09-26：控制器构建、响应性、HotkeyCapture 和 UI 点击/弹窗/主题 smoke 通过；116 个原成员函数体唯一且保持不变。

Mapping preflight now lives in MappingService.h/.cpp. OverlayManager remains in
Validating until the service emits readyForTransaction(id,pack,digest); launchVerifiedAgent then
starts the existing injection path. closeSessionTransport cancels the preflight.
See mapping-pipeline.md for cache, subprocess and startup-options contracts.

Mapping Console v55.5: main.cpp registers MappingService as a QML singleton. MappingEventModel is a bounded 2,000-row view over JSONL events; clearing the view preserves disk logs. Cancel routes through OverlayManager.cancelAttach to reset the owner session; rollback only selects the next injection revision.

`McOverlayMediaShutdownTests` uses a delayed child-process fixture. v55.7 disconnects
media callbacks before member destruction and reaps the child after kill; this
prevents shutdown callbacks from touching destroyed cached state.


v55.8 adds MappingProgressController as a separate QML singleton. The composition
root connects OverlayManager.mappingAttachRequested and MappingService.eventReceived.
The Attach signal includes its UUID and initializes presentation silently. A
transaction-scoped `mapping-fallback` service event opens the existing progress
window once, for automatic resolution or a mapping diagnostic; verified cache and
authored mapping paths never request it. UI events from a superseded UUID cannot
replace the new presentation owner, including delayed session-start events.
The independent ApplicationWindow consumes state only. Stop/close have no edge to
cancel/detach/rollback; final preflight ready ordering is unchanged. Optional
presentation receipts are emitted by MappingServiceProgress.cpp after recheck and
cache promotion; failures in receipt rendering cannot block ready.


v55.9: MappingServiceDynamic.cpp owns real lite watch/backoff/debounce, incremental
state and final-generation validation. MappingService public API adds matchingEnabled,
stopMatching/resumeMatching; main connects the progress controller's separate user
request signals. Stop preserves busy/OverlayManager state and in-flight validation;
only cancel cancels the whole attach. Incomplete matching waits, final drift starts
another generation, and ready still follows validation, identity check and promotion.
Tests add DynamicMappingServiceTests with production service/external subprocess.

## v56.4 Attach transaction ownership

Start at P/src/AttachTransaction.h and OverlayManager.h. Every Attach click creates
an independent UUID + PID/processStart owner. Public transactionId/transactionState
expose Idle/Selected/MappingFastPath/MappingResolving/MappingPaused/MappingVerified/
LoadingAgent/Active/Cancelling/Detached/Failed. Existing State remains the transport
substate for compatibility. MappingService receives the shared transaction;
readyForTransaction/failedForTransaction are the controller authorization boundary.
Callbacks, sockets, queued drains, timers and helper completions check the owner or
operation generation. Process creation time is checked before Agent loading.

ProcessScanner selection is browsing only. cancelAttach invalidates Mapping/loading;
Active ends only through detach (normal authenticated DETACH transaction). A new
Attach cancels the preceding owner and queues behind bounded Agent teardown before
starting its new owner. Transport preference is memoized by PID/processStart and
shared from capture to Agent startup. See MAPPING_ATTACH_AUDIT.md and mapping-pipeline.

v56.5: MappingService.runtimeBinding() returns the currently validated anchor and
defining-loader type/instance. launchVerifiedAgent pins these in Agent options and
rechecks transaction ownership/process identity after observable callbacks before
starting either loader. HELLO authenticates transport; BINDING_READY reports successful
exact JNI lookup and counters; Active/TRANSACTION_COMMIT requires it and RENDERER_READY.
The attach timeout remains armed until binding succeeds. Invalid receipts fail closed.

## v56.9.4 Smart Hotbar persistence

The private smartHotbarConfig storage is a validated QByteArray protocol token,
allowing ordered per-key categories beyond the old 32-bit config. Existing numeric
QSettings values migrate through the shared policy codec. Since v56.9.8,
`smartHotbarConfigFromSetting` recovers the unsigned bits of native Int/UInt
values before decoding (Windows reads a high-bit v2 DWORD as a negative Int).
Text and byte tokens still require strict unsigned fields. Valid legacy settings
become v3 on load, including named profiles. The independent SMART_HOTBAR message carries v3 tokens;
Qt properties and session/readiness authorization remain unchanged.

## Silent Aim target filter

`OverlayManager.aimTargetFilter` is a writable integer Qt property: 0 Normal,
1 Force. Its setter and authenticated `AIM_TARGET_FILTER_CHANGED` path reject
other values. The `features/aimTargetFilter` QSettings field is included in
named profiles by the existing complete-group save/apply flow; missing or
invalid values load as Normal. `sendFeatureSnapshot` sends the independent
`AIM_TARGET_FILTER` command at initial sync, property edits and profile apply.
No `FEATURE_STATE` positional field, Aim Assist setting or readiness rule changed.

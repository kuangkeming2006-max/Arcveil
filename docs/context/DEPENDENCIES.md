# 模块依赖与上下文边界

先读 [INDEX](INDEX.md)。`P/` 表示工程目录 `Mc_Injector-master/`。

## 如何理解箭头与“允许读取内部”

`A → B` 表示 A 使用 B 的接口。回调箭头单独列出，不等同于新增静态 include。
“public interface”在本文中指模块消费契约，不仅指 CMake 的 PUBLIC include 或 C++ 的 public 关键字。

默认只读 B 的入口声明和模块文档。表中“否”表示处理 A 的普通任务不需要读 B 内部；若本轮任务明确涉及 B、接口与实现不一致、或生命周期问题无法由声明回答，可以定点读 B 的相关符号并说明原因。它不是文件访问权限禁令。不能将文件名可见、头文件中有 inline 实现或传递 include 当成扩大上下文的理由。

## 跨进程、UI 与构建依赖

| A → B | 为什么需要 | 使用的 public interface | 具体入口 / 证据 | 允许 A 读取 B 内部？ |
| --- | --- | --- | --- | --- |
| qml-ui → controller 会话 | 启停、显示状态、编辑设置 | `OverlayManager` singleton；`attachToProcess/detach/refreshBedCache/saveConfig/applyConfig/removeConfig`；`state/attached/busy/targetPid/gameState*/feature properties` | `P/src/OverlayManager.h` 的 Q_PROPERTY、Q_INVOKABLE、slots、NOTIFY；`P/src/main.cpp` 注册 `McOverlay 1.0` | 否；先读元对象声明 |
| qml-ui → controller 进程模型 | 扫描、选择、卡片显示 | `ProcessScanner` 的 model roles、`selectedPid/refreshing/scanProgress`，`refresh/selectProcess/processForPid` | `P/src/ProcessScanner.h`；`qml/ProcessCard.qml` 的 `selectRequested/attachRequested` | 否 |
| qml-ui → controller 服务 | 窗口设置、API 查询、皮肤、黑名单、热键捕获 | `AppSettings`、`ApiKeys`、`HypixelApi`、`SkinProfile`、`Blacklist`、`HotkeyCapture`；`SkinCuboidGeometry` | `P/src/main.cpp` 的注册；同名服务 header（ApiKeys 对应 ApiKeyStore） | 否；按实际属性只读一个服务 header |
| qml-ui → controller 主题 | 控制器配色、缩放、纹理和标题栏 | `Theme` 单例提供调色板、`themeChanged` 和 `syncWindowChrome`。设置页通过 `AppSettings` 写入偏好 | `P/src/ThemeManager.h`、`P/src/AppSettings.h`、`P/src/main.cpp` 单例注册区 | 不依赖游戏内 ImGui 调色板或 IPC |
| controller → qml-ui | 启动窗口、标记启动完成 | `qrc:/qml/Startup.qml`、`qrc:/qml/main.qml`；根对象 `startupReady`，splash 的 `phaseText/completed/failed` | `P/src/StartupLoader.cpp::loadMain/showMain/fail`；QML 根属性 | 否；启动任务可读根对象绑定区 |
| qml-ui → controller lifecycle | 退出和生命周期事件记录 | context property `Lifecycle` 的 `requestExit/record` | `P/src/ApplicationLifecycle.h`、`main.cpp` 的 `setContextProperty` | 否 |
| controller → ipc → agent-runtime | 控制注入后的会话和同步设置/网络结果 | 换行文本命令 `STATE/DETACH/FEATURE_STATE_V3` 等；并非 DLL 函数调用 | `OverlayManager::writeAgentCommand/send*Snapshot` → `IpcClient::run` 的 LineHandler → `AgentRuntime::handleControlLine` | 普通任务否；修改消息时允许对读两端对应分支 |
| agent-runtime → ipc → controller | 上报 readiness、快照、Agent UI 修改、查询/媒体动作 | `HELLO/HOOK_READY/RENDERER_READY/GAME_STATE/*_CHANGED` 等 | `AgentRuntime::sendHandshake/telemetryMain` → `IpcClient::sendLine` → `OverlayManager::readAgentMessages/processAgentLine` | 同上；完整消息族见 [ipc](modules/ipc.md) |
| controller → attach-helper | 常规 JVM Attach 启动 | CLI 参数 PID、DLL、options；退出码/标准错误；`loadAgentPath` | `OverlayManager::attachToProcess/handleAttachFinished`；`P/attach-helper/src/com/mcoverlay/attach/AttachHelper.java` | 否；仅启动失败诊断读 CLI/错误分支 |
| controller → native-loader | Attach 可恢复失败的后备路径 | CLI PID、DLL、options；退出码 | `OverlayManager::startNativeLoaderFallback`；`P/native-loader/main.cpp` | 否 |
| attach-helper / native-loader → jvm-hooks | 进入目标 JVM 内 Agent | `Agent_OnAttach` / `McOverlay_Start`；正常加载也支持 `Agent_OnLoad` | `P/agent/McOverlayAgent.def` 与 `jvm.cpp` 的 C 导出 | 否；只依赖导出与 options |
| controller 构建 → Agent/工具构建 | 保证可部署布局 | CMake target 依赖和文件输出，不是链接 Agent ABI | 工程 `CMakeLists.txt::mc_overlay_runtime_files`；`agent/McOverlayAgent.dll`、`tools/McOverlayAttachHelper.jar`、`tools/McOverlayNativeLoader.exe` | 否；读 CMake 即可 |
| MediaSessionService → media-helper | 系统媒体状态、频谱和播放动作 | 辅助进程命令/输出；最终桥接 `stateChanged/spectrumChanged`、`previous/next/togglePlayback` | `P/src/MediaSessionService.h/.cpp`、`P/media-helper/WindowsMediaBridge.cs` | 否；仅媒体进程协议问题定点读双方 |

## Agent 内部依赖

| A → B | 为什么需要 | 使用的 public interface | 具体 header / callback | 允许 A 读取 B 内部？ |
| --- | --- | --- | --- | --- |
| jvm-hooks bootstrap → agent-runtime | JVM 导出委托运行时启停 | `AgentRuntime::start(JavaVM*, options)`、`stop(vmUnloading)` | `jvm.cpp` include `src/AgentRuntime.h` | 否 |
| agent-runtime → jvm-hooks JVM 适配 | 获取 VM/JVMTI、线程局部 JNIEnv | `jvm::resolveJavaVm/resolveJvmti/ScopedThreadEnv` | `P/agent/jvm.h` | 否；线程附着/卸载故障可定点查实现 |
| agent-runtime → jvm-hooks OpenGL | 安装帧回调并有序停止 | `OpenGlHook::install/disable/waitForIdle/remove`、`FrameCallback` | `P/agent/opengl_hook.h` | 否 |
| jvm-hooks OpenGL → agent-runtime | SwapBuffers 提交前通知 | 注册的 `frameEntry(void*, HDC)` → `beforeSwapBuffers` | FrameCallback；hook 只持 context 指针，未 include AgentRuntime | 否；不得根据 context 读取 runtime 私有成员 |
| agent-runtime → game-bindings | 解析、取样、输入协调、游戏逻辑、释放 | `runResolver/runBedScanner/sample/sampleCamera/snapshot/updateGameplay/sampleBow`；`setInputCaptured/maintainInputReleased`；`release/abandon` 等 | `P/agent/bindings/GameBindings.h` 的 public 方法与 `GameSnapshot/GameplaySettings` | 否；不得读取 BindingCache |
| agent-runtime → renderer | 传快照、画帧、消费 UI 动作 | `OverlayRenderer::render`、`set*Snapshot/setFeatureSettings`、`consume*`、`shieldAttacker`、清理接口 | `P/agent/overlay_renderer.h`；runtime header 也直接包含该头 | 否 |
| renderer → game-bindings 数据契约 | 投影实体、床、轨迹、玩家状态 | `GameSnapshot/WorldCameraSnapshot/EntityMarker/BedMarker/PlayerIdentity` | `overlay_renderer.h` include `bindings/GameBindings.h` | 否；仅值类型，renderer 不持 GameBindings 实例、不调用 JNI |
| game-bindings → jvm-hooks 逻辑变换 | Java 方法回调到绑定逻辑 | `Live*Transform::install/ready/setEnabled/stop/abandon`（按具体类提供的接口）；`LiveInteractionObserver` 回调 | `P/agent/bindings/Live*Transform.h`、`LiveInteractionObserver.h`，经 GameBindings.h 引入 | 否；变换签名/回调时序问题才读对应头中的实现 |
| jvm-hooks 逻辑变换 → game-bindings | 在游戏输入/移动/包发布/相机边界执行绑定逻辑 | install 时提供的 owner+回调；例如 `beginLogicalMovement/consumeLogicalInteraction/serializeLogicalPacket` | `GameBindings::updateGameplay` 注册的 lambda；`Live*Transform` 的 JNI dispatch | 否；这些是 callback contract，并非把 GameBindings private 方法变成 public |
| renderer → jvm-hooks WndProc | 拦截窗口输入、恢复并排空回调 | `WndProcHook::install/restore/installed`、Handler | `P/agent/wndproc_hook.h` | 否；`procedure` 虽 public，但只为内部链比较，不是业务入口 |
| jvm-hooks WndProc → renderer | 将 Win32 事件投递到独立 input bridge | `handleWindowMessage/onWindowMessage` callback，`OverlayInputState` context | `OverlayRenderer::initialize` 安装 Handler | 否；不能在 hook 中解引用 renderer 私有状态 |
| agent-runtime → ipc transport | 连接、发消息、取消阻塞读取 | `IpcClient::run/sendLine/cancel` | `P/agent/ipc_client.h` | 否；限长和断线问题才读 readLoop |
| ipc transport → agent-runtime | 传连接、收到一行、关闭、断线事件 | EventHandler / LineHandler；handler false 结束控制循环 | `IpcClient::run` 与 `AgentRuntime::workerMain` | 否；transport 不 include runtime |
| renderer → renderer 支撑组件 | blur、IME、颜色/动效/导航、媒体键沿 | GaussianBlur、TSF helper、UiColors/UiMotion/UiPreferences/FeatureNavigation/MediaHotkeyEdges | `P/agent/gaussian_blur.h`、`tsf_candidates.h` 和对应纯值头 | 同模块可按职责查；不要顺带读取 stb_image 等第三方实现 |
| Agent 各模块 → logging/options | 诊断和启动参数 | `log::info/error` 等、`AgentOptions` | `P/agent/src/AgentLog.h`、`AgentOptions.h` | 否；本轮视作 runtime 的支撑接口 |

## 现有跨目录例外与模块内服务关系

2026-10-02：renderer 的 `ui/UiModel.h` 与 `ui/ClickGui.h` 增加无 Win32/JNI 的 UI
边界。Windows renderer → ClickGuiRefs/ClickGuiSnapshot/ClickGuiHost → UI 绘制。
运行时与控制器仍通过原 OverlayRenderer public 契约访问 FeatureSettings。字号与字重
新增独立 GUI_TYPOGRAPHY / GUI_TYPOGRAPHY_CHANGED，不扩展既有 V3 位置字段。
controller → ui/GuiTypography.h 为另一纯值跨目录依赖，仅校验边界和权重。

2026-10-08：controller / agent-runtime → ui/GuiLayout.h 仅依赖 GUI 元素缩放的纯值
范围策略。GUI_ELEMENT_SCALE / GUI_ELEMENT_SCALE_CHANGED 是独立 IPC 消息；renderer
通过 setGuiElementScale / consumeGuiElementScaleChange 保持原 dirty mailbox 边界。
GUI 元素缩放不改变其他窗口或 HUD 使用的共享 uiScale。

| A → B | 原因 | 使用的接口与入口 | 内部读取策略 |
| --- | --- | --- | --- |
| controller → game-bindings 下的纯策略 | 验证 Smart Hotbar 打包值并迁移旧配置 | `mcoverlay::hotbar::decode` / `encode`，`P/agent/bindings/SmartHotbarPolicy.h`；`OverlayManagerCodec.internal.cpp` | 允许读此纯值契约头；不允许据此扩展到 GameBindings.cpp/JNI。未来可另议 shared-contracts，机械拆分阶段不搬路径 |
| agent-runtime → 同一纯策略 | 校验、打包与投影 `SMART_HOTBAR` | 同上，`AgentRuntimeControl.cpp`、`AgentRuntimeFeatures.cpp`、`AgentRuntimeFrame.cpp` | 同上 |
| game-bindings → MappingProvider / BedWarsState / 策略 | 映射字典冻结、队伍与 sidebar 解析、轨迹/瞄准纯计算 | `MappingRegistry/MappingDictionary`，`bedwars` 函数；`AimControl/TrajectoryMath/SafeWalkPolicy/SmartHotbarPolicy/KnockbackEvidence` | 同模块，按需读对应 header；不默认读全部策略 |
| HypixelApiClient / PlayerStatsService → ApiKeyStore | 取 API key 与配置更新 | `P/src/ApiKeyStore.h`，`changed` 信号；main.cpp 连接 reloadConfiguration | 否；key 存储实现无需带入 UI/IPC 上下文 |
| controller composition → PlayerStatsService | 发现玩家、比赛状态驱动查询，再回传结果 | `playerFound→enqueuePlayer`、`matchStateChanged→setMatchActive`；`statsReady/statsFailed→publishPlayerStats/publishPlayerStatsError` | `P/src/main.cpp:79–108` 和两个 header；不读 HTTP 实现 |
| controller composition → BlacklistService | 玩家身份、会话同步和 Agent UI 修改 | `playerIdentityFound→observePlayer`、`agentSessionReady→synchronizeAgent`；`commandReady→sendBlacklistCommand`；`blacklist*Requested/*Changed` | `P/src/main.cpp:83–98`；仅信号/slot 契约，消息变更再读 codec 区 |
| controller composition → HypixelApiClient | Agent 请求查询、结果回传 | `hypixelQueryRequested`；`stateChanged/statsChanged/statusMessageChanged/errorMessageChanged` → publish lambda → `publishHypixelResult` | `P/src/main.cpp:79–129`；lambda 是组合层，不是 OverlayManager 直接依赖网络实现 |
| controller composition → MediaSessionService | 双向媒体状态/动作 | `stateChanged/spectrumChanged→publishMediaState/publishMediaSpectrum`；`mediaPreviousRequested/mediaNextRequested/mediaToggleRequested` | `P/src/main.cpp:129–140`；普通 UI 任务不读取 C# helper |

## 测试依赖例外

`McOverlayControllerResponsivenessTests` 直接编译 OverlayManager 与 ProcessScanner，并以 friend 访问会话内部；
`McOverlayRendererTests` 直接编译 renderer、WndProc、blur、TSF、AgentLog，并用 `OverlayRendererTestAccess` friend 访问 renderer。
这是受限测试接口，不应扩散到生产模块。

`RegressionPolicyTests.cpp` 读取 GameBindingsLogical/Gameplay/Hotbar/Movement/Snapshot/Resolve.cpp 的函数范围与 tsf_candidates.cpp 的源码片段；
`LogicalPipelineHookTests` 直接使用 transform 头与 Java fixture；
`ControllerUiSmoke.h` 使用根属性、objectName 和真实 UI 点击。这些依赖已随本次文件迁移更新，不能仅看 C++ include 图。

## 边界结论

当前边界主要靠类接口、进程隔离和开发约定维持；Agent 的 PRIVATE include 目录覆盖 src、agent 根与 bindings，编译器并未强制上述逻辑模块隔离。
jvm bootstrap 与 runtime 有双向源码依赖，属于启停入口与 VM 适配两个方向；callback 形成的反向运行时边不能误判为相互 include。
优先保持既有接口和生命周期；建立独立库、缩小公共 header 或统一协议 schema 都属于后续架构改动，不能混入机械搬迁。


## 2026-09-26 拆后核对

跨模块依赖、IPC wire protocol、导出和 public 类接口未变。源码入口迁移如下：

- controller 管道读写 → OverlayManagerTransport.cpp；业务协议 → OverlayManagerProtocol.cpp/Services.cpp；持久化 → Config.cpp。
- runtime 控制协议 → AgentRuntimeControl.cpp；发送/格式化 → Telemetry.cpp；feature 编码 → Features.cpp；帧调用 → Frame.cpp。
- binding hook 注册仍是 GameBindingsGameplay.cpp::updateGameplay；TLS 分别唯一归 Logical.cpp/Movement.cpp。
- renderer 后端资源 → overlay_renderer_backend.cpp；输入 → _input.cpp；绘图 → _draw.cpp 与各 private render 块。内部头不供 runtime/controller 消费。
- QML 组件通过显式 host 读取根状态、信号写回；根仍连接同一套 controller singletons。未建立新的跨进程通道。
- 两个直接编译产品实现的测试目标均已同步全部对应 source；十二个新增 QML 全部入资源清单。

## Mapping pipeline v55.1

- game-bindings registry → MappingPack loader → P/mapping/Json.h（纯 C++、无 Qt/JNI）。契约见 MappingPack.h；解析整包后才注册，freeze 后不替换。
- Agent 构建/部署 → mappings/default-v1.json 外部数据。DLL 相对路径解析；controller runtime copy 与 install 必须同时携带 pack。
- Gameplay → BindingCache 的接口不变；实际混淆名仅存在于外部 pack。

## Mapping pipeline v55.2

- mapping-pipeline → attach-helper CLI → MappingProbe Agent_OnAttach. This probe
  is independent of the main Agent and its freeze lifecycle; it has no gameplay
  hooks. Contract: hex UTF-8 JSON request with output path / UUID; bounded JSON
  snapshot with installed class data, process identity and matching UUID.
- Analyzer → shared MappingPack schema and Qt Core process/hash/atomic files.
  No Agent runtime/renderer dependency. See modules/mapping-pipeline.md.

## Mapping pipeline v55.4

- controller OverlayManager → MappingService (QObject prepare/ready/failed/cancel)
  → independent MappingAnalyzer QProcess, before main Agent attach.
- MappingService → MappingCache immutable artifacts and atomic index; a failed
  candidate cannot replace verified. Mapping Console will consume JSONL events.
- controller → AgentOptions startup mapping path/hash → GameBindings constructor
  → MappingRegistry loader. This extends startup options, not control IPC; freeze
  and registerMappingDictionary are unchanged. MappingPack verifies SHA-256 and
  parses the same buffer to avoid a hash/read race.
- Analyzer → MappingProbe::Agent_OnAttach / McOverlay_Start via existing tools;
  private JVM tests cover both standard Attach and DisabledAttach native fallback.

## Capture transport v55.6
Analyzer CaptureClient → AttachHelper/NativeLoader → independent MappingProbe uses
UUID-scoped chunked JSONL files, with per-frame/object limits and required completion.
Lite requests metadata only and emits no mapping candidate. CAPTURE_PATH and
SNAPSHOT_STATS are new structured diagnostic events; controller JSONL envelope is
unchanged. The main Agent pack/freeze interface is unchanged.

## Two-stage capture v55.7
MappingService → Analyzer inspect --pack now performs metadata capture → structural
candidate scope → selected bytecode/CP capture, including the final recheck. The
select/inspect-detail boundary is a candidate JSON file bound to the live process,
loader instances and metadata digests. Attach passes a short temporary request-file
reference; Probe copies it before starting its native worker. ProbeProtocol.h tags
file failures for JSONL diagnostics. Default pack deploys v2 plus retained v1; Agent
registration/freeze, Gameplay and control IPC remain unchanged.


## Mapping progress v55.8
qml-ui → MappingProgressController → MappingProgressModel/filter models is a
presentation-only boundary. OverlayManager.mappingAttachRequested(pid, UUID)
initializes a new hidden presentation session; MappingService's scoped
`mapping-fallback` event opens the existing window once for that owner. No
progress-window action reaches Agent registry, detach, rollback or
preflight cancel. Closing the separate window does not destroy the controller.

MappingService.eventReceived → MappingProgressController is one-way structured
presentation input. Analyzer adds symbol-started and runtimeMapping evidence;
MappingServiceProgress adapts raw attempts to provisional rows and final receipts.
Cache proof symbols are optional UI metadata, not an extra verification authority.

## Dynamic service matching v55.9
MappingProgressController.stopMatchingRequested/resumeMatchingRequested →
MappingService.stopMatching/resumeMatching controls the real watch QTimer.
This edge never calls OverlayManager.detach/cancel or Agent IPC. The return edge
is structured service events; QML does not select classes or schedule retries.

MappingServiceDynamic → Analyzer lite/select/selected-detail/incremental state
operates before main-Agent resolve. State retains accepted bindings and unresolved
symbols; selected generations independently validate/recheck before cache promotion.
ProbeProtocol::RuntimeChanged → retryable JSON/exit 5 → service waiting lifecycle.
MappingProbe-v3.dll is the current resident-version boundary. Agent registry/freeze
and normal injection authorization still begin only at MappingService.ready().

### v54 callback 行为边界补充

jvm-hooks 的 hotbar consumed-key callback → game-bindings：可在该按键阶段本地选择 hotbar currentItem，包同步由原版 controller 负责；背包 windowClick 仍留在 input PRE。callback 签名、Java bridge 和 IPC 均未改动。

## Attach transaction/cache v56.4 (current)

OverlayManager -> shared AttachTransaction -> MappingService -> capture/resolve/live
validation/cache; typed readyForTransaction UUID returns loading authority to the
same owner. QML selection has no edge to Agent session ownership. Cancel Attach ->
OverlayManager.cancelAttach invalidates preflight/loading; Active Detach -> existing
Agent DETACH IPC. MappingProgressWindow close only changes presentation visibility.

Cache candidate/reference selection is family/version/identity scoped. Analyzer
required metadata identity supplies cheap candidate detection; current selected live
validation + installed mapping identity + final runtime/PID check authorize reuse.
Cache v2 immutable objects publish through an atomic index pointer; old runtime
fingerprints are retained as diagnostic receipts, not reusable keys. Probe-v8 uses
scoped lite/detail and remembered transport; no registry mutation or new Agent IPC.

v56.5 supersedes the fast-path portion above: Cache -> portable bindingIdentity proof
-> Probe-v13 compact required check -> Analyzer validate-cache -> MappingService
runtimeBinding -> pinned Agent GameBindings JNI lookup -> BINDING_READY -> Controller
Active (also requires renderer readiness). Cold/miss/drift retains full validation and
atomic cache publication. Immutable installed-content proof never contains loader
instance authority; each attach supplies a fresh current-process loader pin.


## v56.7 version / API boundary

MappingService → `agent/bindings/VersionAdapter.h` is a pure-value API support
policy dependency (no JNI, Qt or BindingCache access). Cold-start default packs
are checked before missing-class watching; Analyzer receipts remain authoritative
for live validation. Analyzer → the same policy gates full/cache/resolve;
GameBindingsResolve selects it before profile-specific JNI lookup.
`GameBindings::versionCapabilities()` is a published-cache support ceiling,
not a replacement for optional live IDs or hook readiness.
`BindingCache::gameApi()` and InventoryView remain private binding access views,
with no new JNI ownership, IPC or AttachTransaction boundary. See
[MULTIVERSION_REVIEW](MULTIVERSION_REVIEW.md).

## v56.9 modern boundary

MappingService → authored pack catalog/versioned contract → existing Probe/Analyzer
→ fresh runtimeBinding → existing Agent publication/READY boundary remains intact.
Modern GameBindings additionally verifies actual game version and defining loader.
Snapshot/marker rotation and enumeration truncation are process-local values;
no new IPC ownership. Renderer selects GL2/GL3 by actual context and still consumes
GameSnapshot, never mapping names or version numbers. WorldProjection and modern
unsupported gameplay are gated by VersionCapabilities at the binding boundary.

## v56.9.2 Snapshot-tier request boundary

MappingService -> Analyzer `inspect --capture-tier` -> `CaptureClient.h` pure
`planCaptureRequest/captureRequestStats` -> MappingProbe-v16 retains the same
bounded request-file transport and normal Attach/NativeLoader tools. Detection
uses fixed independent environment witnesses; installed authored packs enter
offline `identify`, and Cache candidates enter only after current version/family
are established. `Cache::knownPacks()` does not feed an environment Probe request.

The `detection`, `vanilla-validation`, `modded-validation` and `structural` tiers
control capture scope, not validation authority. Current environment loader
type/instance pins later captures; every path still publishes a coherent
transaction-owned Verified Runtime Context before normal Agent loading.
`CAPTURE_REQUEST`/`SNAPSHOT_STATS` expose actual request/class/work sizes, and
`mapping-fallback` remains the sole automatic Mapping-window trigger. No new
Agent control IPC, game-module dependency or JNI ownership boundary is introduced.
See [mapping-pipeline](modules/mapping-pipeline.md) and
[Snapshot review](V56_9_2_SNAPSHOT_REVIEW.md).

## v56.9.3 gameplay diagnosis boundary

Agent-runtime reads the public, value-only
`GameBindings::gameplayDiagnostics()` facade; it does not inspect BindingCache or
infer optional JNI/hook/action readiness from UI toggles. The frame publishes a
bounded observation in the existing telemetry mailbox. Telemetry sends optional
protocol-1 receipts; Controller authenticates and bounds them before logging and
emitting `agentGameplayDiagnostic(QJsonObject)`. This is an observation edge,
also persisted through MappingService's current-owner transaction event log,
with no path to settings, capability overrides, or Attach Ready authorization.
See [agent-runtime](modules/agent-runtime.md) and [ipc](modules/ipc.md).

## v56.9.4 Smart Hotbar value boundary

Renderer FeatureSettings -> runtime -> GameBindings GameplaySettings retains nine
ints, now packed ordered category lists (eight nibbles each). Runtime publishes
complete hotbar::Config snapshots. Controller <-> runtime uses validated v3 tokens
through the existing independent SMART_HOTBAR message family and QSettings field.
Controller continues using only the pure-value policy/codec, never JNI.

## v56.9.5 Silent Aim identity boundary

GameBindingsSnapshot -> EntityMarker.player remains actual class / exact world-player
object classification. Correction in v56.9.6: Renderer and game-bindings share only
existing classification/geometry data, never a target eligibility predicate. ESP
keeps its pre-Force863b92b rendering behavior; only Silent Force broadens aim
identity qualification. Presentation switches, teammate visibility and projection
are not targeting authorization. Both run in the Agent and share GameSnapshot;
no new entity wire protocol is needed. Controller/runtime add the independent
AIM_TARGET_FILTER 0|1 message family; GameplaySettings projects the typed policy.
LogicalFrameInput includes the effective filter in existing context cancellation.

## v56.9.7 Force transaction health boundary

AimTargetPolicy removes only Force's target-health requirement. Gameplay and final
JNI stages share CombatTargetValidation's current-world player classification;
Normal retains its old health gates. InteractionCommand carries frozen targetFilter
with intent/target/rotation proof inside the Agent. LogicalStateController checks
that policy when revising, executing or completing a command; this adds no wire
fields and does not change ESP or Smart Hotbar. Health-independent target validity
is never a rendering predicate. New JNI validator tests use function-table doubles;
historical/current production WGL parity still guards original ESP output.

# game-bindings

返回 [INDEX](../INDEX.md)；依赖见 [DEPENDENCIES](../DEPENDENCIES.md)。`P/` = `Mc_Injector-master/`。

## 责任与最小入口

目标 JVM 内的游戏适配层：映射发现、JNI ID 缓存、取样与游戏逻辑、床扫描、逻辑 hook 的绑定 owner。
先读 [GameBindings.h](../../../Mc_Injector-master/agent/bindings/GameBindings.h) 的数据结构和 public 段；
映射问题才读 [MappingProvider.h](../../../Mc_Injector-master/agent/bindings/MappingProvider.h)。

| 接口 | 消费者 / 语义 |
| --- | --- |
| GameSnapshot、WorldCameraSnapshot、EntityMarker、BedMarker、PlayerIdentity、轨迹结构 | runtime/renderer 使用的值类型快照，不携带可任意跨线程操作的 JNI 所有权 |
| GameplaySettings、updateGameplay | runtime 投影功能设置并执行绑定逻辑 |
| runResolver/registerMappingDictionary/markResolverUnavailable | 解析线程与注册阶段；启动后 freeze |
| runBedScanner/requestBedRescan | 后台扫描与原子/event 重扫请求 |
| sample/sampleCamera/sampleBow/snapshot | 渲染路径取样；snapshot 返回值副本 |
| setInputCaptured/maintainInputReleased/gameScreenOpen | 游戏与 overlay 输入所有权协调 |
| serializeLogicalPacket、silentAvailable/silentAttackAvailable、aimTargetId/aimAttackTargetId | runtime/逻辑钩子的能力、目标和包边界 |
| enqueueDebugChatLine/enqueueWarningChatLine/publishDebugChat | 排队和在正确 JNI 上下文发布本地聊天 |
| release/abandon | 正常 JNI 清理与 VM 不可用时停止访问 |
| gameplayDiagnostics | 纯值诊断：当前 core publication、实际观察的 optional binding predicates、hook readiness 与真实调用/本地动作计数；不能授权 Ready 或证明服务器接受 |

## 内部边界

MappingProvider 是纯字典/环境/registry：客户端 family 检测、候选映射、schema 校验、注册冻结。
`MappingRegistry::candidatesForAnchor()` 在 family Unknown 时只返回 authored Vanilla
成员候选，保持 Unknown 且不增加身份置信度；命中相同名称不能选择更高 priority 的
Lunar/Forge。已知 family 继续保持原 provider priority。实际版本、客户端身份与最终
验证授权由 mapping-pipeline 提供，registry 的候选结果不能替代它们。
注册表也不再给“当前 pack 中唯一 anchor”增加 family 分数；Vanilla class/launch
命名模式不能证明 Vanilla 身份。Forge/Lunar 的独立 marker 和 launch evidence 保留。
MappingPack.h/.cpp 读取 versioned JSON pack；MappingSymbols.inc 仅维护稳定 logical keys。默认数据来自 DLL 旁 mappings/default-v2.json（源文件 P/mapping/packs/default-v2.json；v1 保留用于兼容/parity），缺失或损坏会 fail closed，没有编译进 DLL 的 symbol fallback。Gameplay 仍仅消费 BindingCache。
BedWarsState 是语言无关的 sidebar、队伍/羊毛/皮革颜色与 threat 分类。
AimControl、SilentLockCoordinator、TrajectoryMath、SafeWalkPolicy、SmartHotbarPolicy、KnockbackEvidence 各自提供策略或数学/证据结构。
Live*Transform / LiveInteractionObserver 及 MethodWeaver/Native*BridgeBytes 由 [jvm-hooks](jvm-hooks.md) 描述机制；游戏含义和回调决策仍由 GameBindings 所有。

## 实现文件导航（2026-09-26 已拆分）

所有文件位于 `P/agent/bindings/`，仍实现同一个 GameBindings 类。

| 文件 | 职责 / 入口符号 |
| --- | --- |
| GameBindings.cpp | 构造/析构、clearException、deleteGlobalRefs/release/abandon |
| GameBindingsCache.internal.h | private nested BindingCache 完整定义，仅 binding 实现使用 |
| GameBindingsResolve.cpp | registerMappingDictionary、runResolver、环境探测、类查找、resolveProfile/resolve |
| GameBindingsSnapshot.cpp | snapshot、sampleCamera、sampleBow、sample |
| GameBindingsInput.cpp | LWJGL 键鼠、focus、setInputCaptured、maintainInputReleased、gameScreenOpen |
| GameBindingsGameplay.cpp | updateGameplay，内部顺序与完整函数体保留 |
| GameBindingsHotbar.cpp | onItemUse、consumeSmartHotbarPress、暂停/恢复移动、processSmartHotbarRequests |
| GameBindingsImpulse.cpp | suppressKnownImpulse |
| GameBindingsBeds.cpp | runBedScanner/requestBedRescan |
| GameBindingsDiagnostics.cpp | 聊天队列与 publishDebugChat |
| GameBindingsLogical.cpp | logical packet/combat/interaction；唯一 synthetic attack TLS |
| GameBindingsMovement.cpp | movement/sprint/heading/jump；两组唯一 TLS |
| GameBindingsFreeLook.cpp | perspective、endFreeLook、相机旋转/角度 |

resolveProfile、updateGameplay、sample 保持整函数；函数内重构不属于本轮。

## 不变量

- resolve 发布后 BindingCache 与持有的 mapping profile 对读取者保持不可变，直到 callback drain 后释放。不能因为拆分暴露 cache setter。
- JNIEnv 属于线程；global refs 有单一释放路径，local frame/refs 不能随 helper 提取跨出原生命周期。
- snapshot 由 SwapBuffers 渲染线程所有；床 scanner 持有自己的 chunk 状态，经发布缓存交接。
- 逻辑 hook 的 PRE/POST、packet publication、combat geometry 与渲染插值有各自用途；文件迁移不能挪动执行时机。
- 私有 thread_local movement/jump/reentry 状态必须唯一，不能放入各 cpp 自己的匿名空间副本。
- public header 当前包含多种 transform/策略头；renderer 只需要 snapshot 契约，不应沿传递 include 阅读这些实现。
- SmartHotbarPolicy 被 controller 使用是纯值校验例外。现有 Java 版本号源文件与 Bytes header 不由本轮重新生成或选择替换。

## 测试与缺口

已有 MappingProviderTests、BedWarsStateTests、AimControlTests、KnockbackTests、NavigationTrajectoryTests、LogicalPipelineHookTests。
RegressionPolicyTests 按职责文件读取源码，以各完整函数为范围检查顺序，不拼接文件制造顺序。
纯策略/fixture 测试不覆盖实际 Minecraft 客户端映射；无映射 OpenGL smoke 不能证明全部游戏功能正确。
2026-09-26：Agent 构建和上述七个相关测试通过；66 个原成员函数逐字核对为唯一归属。


## v55.1 外部 mapping pack

MappingRegistry 默认构造在 freeze 前加载完整 pack；显式 path 构造供工具与测试使用。注册与 freeze 的互斥和候选优先级保持不变，registerMappingDictionary 仍是 Agent 的最终字典注册接口。MappingPackTests 使用 main fd480a8 的 C++ 导出摘要验证四份字典全部 247 个原字段；额外十个字段承载原 resolver 的 ordered aliases 与 namespace descriptor。详见 [迁移计划](../MAPPING_PIPELINE_PLAN.md) 和 P/mapping/README.md。

v55.4: GameBindings constructor additionally accepts an optional mapping pack path
and digest; registry is constructed from the verified bytes before runResolver.
Default callers still load the adjacent pack. Digest mismatch leaves the registry
unhealthy. No setter or post-freeze registration capability was introduced.

## v54 行为修复（2026-09-26）

- 开启攻击可用性时，TargetSelector 以 eye-to-hitbox 距离筛选；瞄准点仍用于角度，攻击射线仍独立验证 reach/遮挡。
- movement 与 sprint 接管需要实际 Silent Lock 和 control adaptation；MovementIntentResolver 输出原版八方向及输入自带的每轴减速，物理 tick 仍由消费者提交。
- Smart Hotbar 的 consumed-key callback 现在可以直接改选中 hotbar slot，不调用 syncCurrentPlayItem/windowClick；原版 controller 在正常路径同步手持物品。主背包交换仍排队到 input PRE，并保留动作释放、neutral/resume movement packet 边界。
- 手动切槽会使旧槽位的自动补货请求失效。onItemUse 仍只观察与排队。

## v56.4 family boundary

MappingProvider/MappingPack add an explicit Badlion family. A live validated base
Minecraft dictionary may be retargeted to detected Badlion before export; this does
not grant confidence from a family string. Cache references are family scoped in
mapping-pipeline, and Lunar is never a strong reference solely through lastVerified.
Agent registry publication/freeze and Gameplay BindingCache remain unchanged.

v56.5: GameBindings accepts optional BindingLoaderIdentity (anchor signature,
defining-loader type/instance). Production Controller always supplies the current
compact/full validation receipt. findMinecraftClass rejects ambiguous anchors and
requires this exact loader before existing JNI member lookups. bindingsReady() and
resolver counters are read by the resolver worker after runResolver, then published
through AgentRuntime's atomic result. Unpinned legacy smoke callers remain supported.


## v56.7 multi-version foundation

Start at `P/agent/bindings/GameVersion.h`, `VersionAdapter.h`, then
`GameApi.internal.h` and `GameBindingsCache.internal.h::gameApi`.
MinecraftVersion is pack-declared, independent of ClientFamily and MappingNamespace.
Schema-1 packs remain readable (Unknown namespace); default-v2 now uses schema-2
with authored namespace metadata and unchanged symbols/priorities. Structural
remapping labels schema-2 output Custom. Only exact 1.8.9 has a verified Adapter.
Analyzer full/cache/resolve and Agent profile lookup reject unsupported APIs;
MappingService cold start and unsupported receipts terminate with a diagnostic.
GameBindings public facade/lifecycle remains; versionCapabilities reports a support
ceiling, further restricted by live IDs/hooks. Internal borrowed GameApi/InventoryView
own no JNI refs/frames and must stay local to a calling operation.
See [review and remaining assumptions](../MULTIVERSION_REVIEW.md) and
`P/tests/mapping/V56_7_VALIDATION.md` for actual test limits.

## v56.9 modern read-only API

Exact 1.20.1 now selects Modern120Adapter; exact 1.8.9 retains Legacy18Adapter.
`GameBindingsModern.cpp` owns modern lookup/sampling/mouse-capture structure;
`ModernMappingSymbols.inc` is the small external dictionary contract. Names and
type descriptors stay in MappingDictionary, not Adapter version branches.
Modern publication additionally checks actual SharedConstants version, defining
loader, core hierarchy and all required JNI IDs. Added class refs use existing
deleteGlobalRefs/release. GameSnapshot adds rotation and enumeration truncation;
EntityMarker adds rotation. No IPC schema change.
Modern capabilities are EntitySnapshots + MouseCapture. Legacy gameplay/hooks,
inventory, bed scan and world projection remain unavailable on modern; sampleCamera
and updateGameplay explicitly gate their existing paths. Legacy capabilities include
their prior behavior. See [1.20 audit](../MINECRAFT_1_20_REVIEW.md) and
`P/tests/mapping/V56_9_VALIDATION.md`; private JVM tests do not prove real game support.

## v56.9.3 gameplay observations

`GameBindings.h::GameplayDiagnostics` / `gameplayDiagnostics()` adds a fixed-size
value receipt. Binding bits distinguish core publication from optional predicates
actually observed by `updateGameplay`; an unobserved zero is not a missing binding.
Counters increment at the real consumed-key callback, successful mapped local
hotbar operation, and actual placement JNI invocation / true client result.
No counter claims server acknowledgment. Existing feature/input/world/interaction
guards remain the authority. Action-specific block reasons survive a render update
until an action retries/succeeds or the effective feature turns off. Runtime copies
the facade into a bounded mailbox; it never performs JNI through the diagnostic.

## v56.9.4 Smart Hotbar priorities

`SmartHotbarPolicy.h` adds `Config` / coherent `AtomicConfig`, v3 token codecs,
ordered unique category IDs and the shared legacy-item classifier. The existing
`smartHotbarActions` nine-int value boundary now carries up to eight priority
nibbles per key (low nibble first); zero retains vanilla slot selection.
`selectSource` resolves category priority before held/hotbar/inventory preference.
Pearl, Bow and TNT are separate categories. Legacy pressure plates 70/72/147/148
are excluded from Blocks and refill; TNT is also distinct from general Blocks.
Legacy inventory APIs supply the item IDs; modern inventory remains unsupported.
No Java hook signature or mapping symbol changed.

In v56.9.8 the resolver owns `getItem`, `getIdFromItem` and `stackSize` as
shared inventory members. Optional armor failure leaves them intact. Hotbar
selection requires the published item class and ID lookup. Refill additionally
requires the count field and right-click method. Missing item identity is
reported under the existing Items diagnostic bit (8).

## v56.9.7 Silent Aim target identity policy (health-independent Force)

Start at `AimTargetPolicy.h`, then `GameBindingsGameplay.cpp::updateGameplay`.
`AimTargetFilter::{Normal,Force}` is a GameplaySettings value; Force is effective
only with enabled Silent Aim. Normal retains the exact former identity/team/self/
health truth table. Force uses the existing snapshot player classification to
broaden identity qualification without TAB/UUID/names/team/match restrictions.
Its nonself/nonnegative entity ID, finite position and positive-volume Hitbox
checks belong ONLY to aiming. Force never reads or gates on target health;
unknown/NaN/infinite/zero/negative values cannot remove player eligibility. Player ESP never calls this aim-eligibility
predicate: v56.9.5 incorrectly added such a renderer guard; v56.9.6 removes it and
restores the complete pre-Force renderWorldOverlay source from PR11 commit863b92b.
`confirmedPlayer` remains a separate Normal/nametag observation.
Snapshot classification still comes from player class or exact world-player object
membership, with no new JNI mapping or cross-process entity IPC.

Force revalidates fresh current-world targets with `CombatTargetValidation.h`:
nonself and cached player-class OR exact current world-player-list object identity,
never TAB/name/team or health. It owns only scoped JNI local refs and bounds fallback
list work. Normal's snapshot/publication/execution health expressions remain.
`InteractionCommand.targetFilter` is frozen with target/intent/rotation proof and
is propagated through pending, revise, publish, click and execution. Matching also
checks current effective policy; switching away/back cannot revive stale commands
or completion callbacks. Cancelling a matching requirement clears the committed
target immediately, including when no completion arrives. Execution validates the frozen transaction before JNI,
after geometry, and again after swing. No controller/IPC setting format changes.
Existing combat-eye/AABB, FOV/ranges, block/ray/reach and published-target geometry
checks remain; Force publication/execution skip only target getHealth, not validity.
`LogicalFrameInput.targetFilter` participates in logical context invalidation, so
switching filters clears old selection/grace/cooldown/movement and CPS packet proof
through the existing transaction cancellation path. No second aiming algorithm.
TARGET_DIAG reports effective targetFilter plus player classification and Force qualification;
CANDIDATE_SCAN adds bounded per-marker rows every five seconds and an aggregate
summary, separating identity, invalid-marker/live-bounds, FOV/range and ray/reach
failures. `stage=selection|publication|execute`, healthIgnored, liveReject, rayQueried/
rayQuerySucceeded, frozen intent/filter and actual rejection reasons distinguish
health-independent eligibility, player lookup, AABB, FOV/range, query failure versus
occlusion and stale transactions. Existing final selected/ray/attack/commit fields
and attack events remain. Local player health/movement features are unchanged.

`McOverlayAimTargetPolicyTests` covers identity equivalence and Force, geometry and
active-intent switches. `McOverlayAttackPolicyTransactionTests` tests immutable
policy and stale completion isolation; `McOverlayCombatTargetValidationTests` calls
the production validator through JNI function-table doubles and checks that no
Force health getter is invoked. These are not live-client integration tests.

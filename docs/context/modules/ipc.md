# ipc

返回 [INDEX](../INDEX.md)；箭头与读取许可见 [DEPENDENCIES](../DEPENDENCIES.md)。`P/` = `Mc_Injector-master/`。

## 所有权与入口

Controller 用 QLocalServer/QLocalSocket 拥有命名管道服务端；Agent 用 Win32 IpcClient 连接。
协议是换行文本，不共享 C++ ABI 或 QObject。UTF-8 文本字段按具体消息使用 percent encoding，`-` 用作空 token 的约定出现在相应 codec 中，不应泛化到每个字段。

按需阅读顺序：
[ControlProtocol.h](../../../Mc_Injector-master/agent/include/mcoverlay/ControlProtocol.h) →
[IpcClient.h](../../../Mc_Injector-master/agent/ipc_client.h) →
目标消息在 `OverlayManager::processAgentLine/send*Snapshot` 与 `AgentRuntime::handleControlLine/telemetryMain` 的对应分支。
**ControlProtocol.h 只有基础消息说明，不是完整 schema。** Controller 没有 include 该 header；两端存在常量/字段映射重复。

## 核心生命周期

`HELLO 1 <pid> <32-hex-token>` 验证协议版本、目标 PID 和会话 token；控制器 processAgentLine 的认证门之后才处理业务消息。
HOOK_READY 表示 hook 安装，RENDERER_READY 表示真正的 renderer readiness，二者不是同一个里程碑。
STATE/STATE_APPLIED、STATE_CHANGED 同步 visible/interactive。
DETACH 触发已有有序清理，成功后 DETACH_COMPLETE；断管道会隐藏 overlay，DLL 可以继续驻留，不通过 FreeLibrary 自行卸载。

## 实际消息族与两端锚点

下表列消息名和消费路径，不复制序列化实现；字段细节改动必须对读两端。

| 方向 | 消息族 | 发送入口 → 接收入口 |
| --- | --- | --- |
| Controller → Agent | STATE、DETACH | sendStateSnapshot/beginDetach → handleControlLine |
| Controller → Agent | FEATURE_STATE / _V2 / _V3（当前发送 V3） | sendFeatureSnapshot → handleControlLine 的兼容分支 |
| Controller → Agent | AIM_OPTIONS、AIM_ATTACK_CPS、SMART_HOTBAR | sendFeatureSnapshot → 同名 command；packed 值用 SmartHotbarPolicy 校验 |
| Controller → Agent | BIND、GUI_SCALE、BED_RESCAN | sendBindSnapshot/sendGuiScaleSnapshot/refreshBedCache → 同名 command |
| Controller → Agent | GUI_TYPOGRAPHY `<size> <weight>` | sendGuiTypographySnapshot → handleControlLine；size 14–24，weight 400/600/700 |
| Controller → Agent | GUI_ELEMENT_SCALE `<percent>` | sendGuiElementScaleSnapshot → handleControlLine；单个整数 60–150，默认 100 |
| Controller → Agent | HYPIXEL_RESULT、STATS、STATS_ERROR | publishHypixelResult/publishPlayerStats/publishPlayerStatsError → 同名 command |
| Controller → Agent | MEDIA_STATE、MEDIA_SPECTRUM、MEDIA_SETTINGS | publishMediaState/publishMediaSpectrum/sendMediaSettings → 同名 command |
| Controller → Agent | BLACKLIST_RESET、SETTINGS、PRESET、ENTRY、REMOVE、WARNING、SYNC_END（均带 BLACKLIST_ 前缀） | BlacklistService.commandReady → OverlayManager.sendBlacklistCommand → handleControlLine |
| Agent → Controller | HELLO、HOOK_READY | sendHello/sendHandshake → processAgentLine |
| Agent → Controller | RENDERER_READY、STATE_CHANGED | queueRendererReady/queueStateChanged → telemetryMain → processAgentLine |
| Agent → Controller | FEATURE_STATE_CHANGED / _V2 / _V3（当前发 V3）、AIM_OPTIONS_CHANGED、AIM_ATTACK_CPS_CHANGED、SMART_HOTBAR_CHANGED | queueFeatureChanged → telemetryMain → processAgentLine |
| Agent → Controller | BIND_CHANGED、GUI_SCALE_CHANGED | 对应 queue* → telemetryMain → processAgentLine |
| Agent → Controller | GUI_TYPOGRAPHY_CHANGED `<size> <weight>` | packed atomic + revision → telemetryMain → processAgentLine → QSettings |
| Agent → Controller | GUI_ELEMENT_SCALE_CHANGED `<percent>` | atomic + revision → telemetryMain → processAgentLine → QSettings / 配置档案 |
| Agent → Controller | GAME_STATE | queueTelemetry → formatGameState/telemetryMain → processAgentLine |
| Agent → Controller | SCAFFOLD_CONFIG_APPLIED、SMART_HOTBAR_APPLIED、GAMEPLAY_DIAGNOSTIC | accepted control configuration / bounded frame mailbox → telemetryMain → authenticated processAgentLine → diagnostic log / agentGameplayDiagnostic signal |
| Agent → Controller | PLAYER_FOUND、PLAYER_STATUS、MATCH_STATE、HYPIXEL_QUERY | mailbox/queueHypixelQuery → telemetryMain → processAgentLine → controller signals |
| Agent → Controller | MEDIA_ACTION、MEDIA_SETTINGS_CHANGED | queueMediaAction/queueMediaSettingsChanged → telemetryMain → processAgentLine |
| Agent → Controller | BLACKLIST_ADD、REMOVE、WARNING、LAYOUT、SETTINGS_CHANGED（均带 BLACKLIST_ 前缀） | queueBlacklistAction → telemetryMain → processAgentLine → BlacklistService slots |
| Agent → Controller | STATUS、ERROR、DETACH_COMPLETE | control/worker 路径 → processAgentLine 的状态/错误处理 |

Agent 还发送 STATE_APPLIED、FEATURE_STATE_APPLIED、BIND_APPLIED、GUI_SCALE_APPLIED、MEDIA_SETTINGS_APPLIED、BED_RESCAN_ACCEPTED 等 ACK。
当前 controller 的主要分派没有为上述每个 ACK 建独立状态迁移；部分由 smoke 脚本验证。
GUI_TYPOGRAPHY_APPLIED 同样为确认消息；字体不加入 FEATURE_STATE_V3 的位置字段。
GUI_ELEMENT_SCALE_APPLIED `<percent>` 确认独立元素缩放；非法范围/格式返回
ERROR BAD_GUI_ELEMENT_SCALE。元素缩放也不加入 V3 位置字段。既有窗口宽高字段范围扩为 40–150%。
不能仅因协议注释有某个消息就认定 controller 会处理它，未来搬迁也不顺带改变 ACK 消费行为。

GAME_STATE v1 是 15 个空格分隔字段：消息名、版本、sequence、unix-ms、valid、health、max-health、entity-id、x/y/z、loaded-entities、bed-count、mapping、state。
valid=0 时仍需占位数字。controller 校验递增序列、数值与 freshness，session 重置时也要重置序列/认证。
FEATURE_STATE 家族是较长的位置字段协议；V1/V2/V3 与额外 AIM/Hotbar 命令不是可任意排序的字典，禁止只改一端字段位置。

## 分帧、限长与线程

- ControlProtocol.kMaximumLineBytes = 1024；IpcClient.sendLine 和 readLoop 都用此边界。readLoop 还在分帧过程中检查累计 pending；批量到达行为应以该实现为准，不把它描述成无限流缓冲。
- Controller 自己的 kMaximumAgentMessageBytes 为 64 KiB；readAgentMessages 还有 4096 字节块与每轮 64 行 / 64 KiB / 约 3 ms 预算。两端限额不对称，本轮不统一。
- 管道 control worker 解析命令；telemetry 线程格式化和发送上报。IpcClient 写互斥用于多发送来源。
- renderer/runtime 帧回调只发布定长 mailbox / atomic revision；不能把 sendLine 或复杂格式化搬回 SwapBuffers。
- blacklist 同步有 RESET 到 SYNC_END 的边界；布局修改与旧 snapshot 的回声存在 dirty/ack 合并，不是每条收到就覆盖当前拖动值。

## 测试和未来缺口

现有三种 smoke 验证核心握手、STATE/DETACH；OpenGL smoke 还验证 GAME_STATE 无映射帧与 renderer readiness。
ControllerResponsivenessTests 验证生产接收路径及事件循环相关行为。
没有完整的双端协议 schema/黄金样例测试覆盖所有扩展消息、编码、版本兼容及边界长度。后续拆 codec 时应补这些验证，不在本轮修改产品行为。

IPC 是跨模块契约，没有一个现成独立 ipc 库囊括所有业务 codec。

v56.5 startup extension: authenticated Agent sends BINDING_READY <milliseconds>
<jvmtiCalls> <jniCalls> only after exact pinned-loader JNI binding succeeds; failure
sends ERROR RUNTIME_BINDING_FAILED. Controller rejects malformed/zero-count receipts,
checks current transaction/PID/start, and requires both binding and renderer readiness
before Active. HELLO alone no longer stops the attach timeout. Legacy Agents lacking
this receipt cannot silently activate through the current Controller.
普通 UI/renderer 改动读本页即可；消息变更才读取两端对应分支和服务编码入口，不需要加载整个 runtime/controller 大文件。

## v56.9.3 gameplay diagnostic receipts

These are optional additions to protocol 1. Older Agents may omit them. A
configuration receipt never updates Controller settings, authorizes Active, or
claims a mapped action succeeded. Controller accepts them only after HELLO and
for the current transaction owner, validates at most 1,024 bytes with exact
field counts, and publishes `agentGameplayDiagnostic(QJsonObject)` plus the
`AGENT_GAMEPLAY_DIAGNOSTIC` log record containing transaction/PID identity.
Runtime uint64 counters are JSON decimal strings to preserve exact values.
The authenticated Controller also calls `MappingService::recordGameplayDiagnostic`;
the matching live transaction persists the nested receipt as
`AGENT_GAMEPLAY_DIAGNOSTIC` in its existing `events.jsonl` (no debug-console setup
required). Stale/foreign-process/oversized receipts cannot be appended.

`SCAFFOLD_CONFIG_APPLIED <enabled> <same-layer>` and
`SMART_HOTBAR_APPLIED <packed>` confirm validated config receipt only.
Identical values are deduplicated within one pipe session, so unrelated feature
layout updates do not repeat Scaffold/Hotbar diagnostics. Reconnection resets
the receipt deduplication.
`GAMEPLAY_DIAGNOSTIC 1 <seq> <tick-ms> <configured-flags> <input-flags>
<binding-mask> <missing-bindings> <hook-mask> <update-calls> <hotbar-callbacks> <hotbar-actions>
<scaffold-attempts> <scaffold-accepted> <last-block-reason>` reports independent
observations. Config flags are 1 Scaffold intent before server guard, 2 same
layer, 4 SmartHotbar. Input flags are 1 JNIEnv present, 2 overlay interactive,
4 game screen, 8 foreground, 16 input gate open, 32 Hypixel guard applicable.
The guard flag is not an override or a new condition.

Binding-mask bits 1/2 represent the existing Scaffold/Hotbar optional JNI
predicates; 4 means those predicates have actually been observed and 8 means
core bindings are published. Without bit 4, zero optional bits are not evidence
of missing members. Hook-mask bits 1/2/4 represent consumed-key, item-use and
movement-packet hooks. Callback/action/placement counters describe observations
at those actual code points, not UI switches. `hotbarCallbacks` counts the
consumed-key callback only; an installed item-use hook bit does not claim that
an item-use/refill callback occurred. `GameplayBlockReason` in
`GameBindings.h` defines the final reason token; it describes the latest observed
guard, not a replacement for per-feature execution counters.

`missing-bindings` is a bounded group mask, computed only after core binding and
the existing Legacy optional predicates have actually been observed
(`binding-mask & 12 == 12`). Bits are 1 Input/Safewalk, 2 Movement, 4 Inventory,
8 Items, 16 Placement, 32 HotbarKeys, 64 ItemSword class, 128 WindowClick.
It reads immutable cache IDs without new JNI calls. Zero before observation
does not prove completeness; a missing group may include IDs left null by an
earlier short circuit and is not an exact failed-symbol diagnosis.

2026-09-26 导航更新：控制器接收/快照在 OverlayManagerProtocol.cpp，服务消息在 Services.cpp，读写在 Transport.cpp，公共 token helper 在 Codec.internal.cpp；Agent 接收在 AgentRuntimeControl.cpp，发送在 Telemetry.cpp，feature 编码在 Features.cpp。消息格式与字段顺序未改，生命周期 smoke 和控制器响应性测试已运行通过。

## v56.9.4 Smart Hotbar v3

SMART_HOTBAR, SMART_HOTBAR_CHANGED and SMART_HOTBAR_APPLIED accept/carry one bounded
`v3:<flags>:<key1>:...:<key9>` token. Flags retain enabled/refill/sprint/all-names
bits; each key is unsigned decimal uint32, low-to-high nibbles are unique category
IDs 1..8. Zero means vanilla. Invalid flags, duplicates, holes, overflow and extra
fields are rejected. v1/v2 numeric input migrates; new output uses v3. Both shipped
processes must be upgraded together. Controller persists the validated token in
the existing smartHotbarConfig QSettings key, including named profiles. Numeric
legacy receipts from older Agents retain numeric JSON packed values in the
Controller. The current Agent sends canonical v3 strings in SMART_HOTBAR_APPLIED
even for legacy numeric input. The Items diagnostic bit (8) includes a missing
item class or item ID lookup.
No FEATURE_STATE_V3 positional fields changed; receipts remain diagnostic only.

## Silent Aim target filter

Controller `sendFeatureSnapshot` sends `AIM_TARGET_FILTER <filter>` independently
of `FEATURE_STATE*` and `AIM_OPTIONS`. The Agent control worker requires exactly
one literal `0` (Normal) or `1` (Force), rejects any other token/extra field with
`ERROR BAD_AIM_TARGET_FILTER`, and replies `AIM_TARGET_FILTER_APPLIED <filter>`.
That acknowledgement confirms accepted configuration only. Renderer settings
changes travel through the feature revision mailbox to telemetry as
`AIM_TARGET_FILTER_CHANGED <filter>`; authenticated Controller parsing applies
the same exact-token validation and persists the Qt property. Old/missing
configuration fields default to Normal. Existing messages and positional
schemas retain their field counts and meanings.

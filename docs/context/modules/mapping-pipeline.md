# mapping-pipeline

Start here: P/mapping/analyzer/Analyzer.h, P/agent/bindings/MappingPack.h.
P/ means Mc_Injector-master. This module owns pack interchange, standalone
analysis, JSONL events and pre-injection mapping validation; Gameplay consumes
only its existing BindingCache.

## v56.9.1: independent environment and conditional recovery

Current entry points: `Resolver.h::identifyRuntime/validateAuthoredRuntime`,
`MappingServiceDynamic.cpp::identifyTarget/captureAuthoredMetadata/publishRuntimeContext`,
and `AttachTransaction.h::verifiedRuntimeContext`.

Probe-v14 reads bounded, twice-checked `runtimeEvidence` per defining loader:
audited legacy RealmsSharedConstants.VERSION_STRING, modern version.json id,
and ClientBrandRetriever.getClientModName. Modern resource evidence additionally
needs Main or ClientBrandRetriever actually defined by that loader; parent
resource delegation alone is insufficient. Only parsed values and loader receipts
are persisted. Class-name/API candidates are diagnostic, never version authority.
Absent evidence keeps versionVerified=false; Unknown never becomes Vanilla from
an anchor or provider priority. Loader keys are snapshot-local; cross-capture
continuity uses the exact anchor, loader type and current JVMTI object identity.

Vanilla 1.8.9/1.20.1 uses its installed exact authored pack, required-only lite
metadata capture/validation, then a second independent capture/validation. Exact
members, descriptors, hierarchy and defining loader remain mandatory. The
authored-metadata proof has a separate digest domain and no bindingIdentity;
it is not promoted as installed-bytecode Cache/reference evidence. Success
neither resolves structures nor opens the Mapping window. Vanilla mismatch
fails with diagnosis rather than guessing a modified-client mapping.

Modified clients first detect the current environment, then try compatible
Cache, installed authored revalidation (including PR #9 recovery), compatible
same-version authored data, and only then structural resolution/reference retry.
Final capture rechecks independent environment as well as installed proof.
`identity-proof` derives old verified Cache proof material offline; it cannot
replace current `identify` evidence. Modern Forge remains terminal Unsupported.

All paths publish one transaction-owned Verified Runtime Context containing
transaction/PID/start identity, actual version/family, selected dictionary and
namespace, pack hash, loader, proof mode and Adapter. Finalize checks this
receipt. Existing readyForTransaction and Agent loader/hash boundary stay intact.
The sole automatic UI trigger is transaction-scoped `mapping-fallback` with
mode automatic/diagnostic; beginning a transaction is silent. Closing the window
does not cancel it. See [audit](../V56_9_FAST_PATH_AUDIT.md) and
[validation](../../../Mc_Injector-master/tests/mapping/V56_9_1_VALIDATION.md).

## v55.2 entry points

- MappingAnalyzer inspect: offline snapshot inspection or --pid / --java live
  attach through the existing AttachHelper and a separate MappingProbe.dll.
- MappingProbe::Agent_OnAttach: dedicated JVMTI environment, no render/game hooks,
  no retransformation request, no registry writes. Gets installed bytecodes and
  constant pools, fields, methods, superclasses, interfaces and defining loaders.
- Each class is read twice; changed data aborts. This is not a JVM-wide atomic
  snapshot. Before injection the later service must recapture and compare.
- inspectSnapshot: loader-group canonicalization, SHA-256 content fingerprint;
  PID/process creation identity/request UUID tracked separately. Ambiguous loader
  groups fail closed. No selection solely by a class name across loaders.
- validate without --snapshot reports schema-only, injectionReady=false. Runtime
  member validation and automatic resolution are described under v55.3 below.
- diff: exact symbol changes and pack digest/metadata changes.

Capture transport now uses chunked JSONL (v55.6) without an aggregate file-size
ceiling: 64 KiB chunks, 512 KiB frames, 48 MiB per object, 16 MiB per JVMTI
binary buffer. Legacy whole-JSON offline input remains bounded at 64 MiB; packs
at 2 MiB. Probe output is published by rename; JSON tool output uses QSaveFile. Tool stdout is JSONL
with eventVersion=1, event and event-specific fields; nonzero exit indicates
failure. Agent uses no Qt; Analyzer links Qt Core.

Tests: MappingAnalyzerTests, Run-MappingCapture.ps1 (private transformed JVM).
Lunar production compatibility requires a real Lunar run; this fixture proves
only installed-bytecode capture through standard JVMTI. Lack of capabilities or
Attach support fails closed and is not hidden with disk/JAR fallback.

JVMTI reference: https://docs.oracle.com/en/java/javase/17/docs/specs/jvmti.html#GetConstantPool

## v55.3 resolver / live validation

`validate --pack FILE --snapshot FILE` checks required core bindings using
contracts-v1.json: defining-loader scope, hierarchy, exact descriptors and
static/instance modifiers. Authored optional mappings retain the Agent's
existing capability behavior. `resolve` additionally requires *every nonempty
automatically mapped symbol* to pass final live validation before export.

`resolve --pack FILE --reference VERIFIED_SNAPSHOT --snapshot TARGET --out
CANDIDATE [--write-pack OUTPUT]` compares class hierarchy, descriptor/field/method
structure, normalized installed bytecodes and incoming class/member references.
Names have weight zero. Every symbol has evidence, confidence, threshold and
margin. Confidence 0.99 is a conservative rule-based acceptance tier, not a
calibrated statistical probability; threshold is 0.98. A unique exact eligible
match has margin 1; ambiguous/unresolved matches have confidence/margin zero.
No bytecode-less class is accepted without cross-reference evidence. Unsupported
dynamic bootstrap data fails closed rather than being guessed.

A verified reference snapshot is required for automatic migration. Without one,
the tool writes a diagnostic candidate and exits 4; it never writes --write-pack.
The first known runtime can bootstrap a reference after an authored pack passes
live validation. Structural fixtures prove rename recovery and rejection paths,
not arbitrary Lunar-version coverage. Template contracts have 257 logical keys;
three currently unconsumed values remain explicit authored/reserved data.

Tests: Test-Resolver.py exercises the whole schema with renamed classes/members,
ambiguity, absent reference, and wrong optional object descriptor. Bytecode
normalization resolves constant-pool indices, excludes member names/debug data,
normalizes branch destinations, and retains typed reference/call graph edges.

## v55.4 Injector boundary and cache

`P/src/MappingService.h` is the QObject API: prepare / cancel / rollback,
busy/status/fingerprint/logPath, ready(pack,digest), failed(reason), eventReceived.
OverlayManager remains Validating until ready; only then does it start IPC and
the existing Attach / NativeLoader main-Agent path. Cancellation invalidates the
operation generation. Child process output is JSONL with bounded memory and a
32-event / 5 ms drain budget; no child-process waits run on the Qt GUI thread.

Preflight: installed snapshot → fingerprint cache → authored pack live validation
→ on failure Analyzer resolve using last verified snapshot → independent candidate
validation → second snapshot / PID creation-time check → atomic cache promotion
→ normal injection. No reference or ambiguous evidence means no injection.
Known authored dependencies may be loaded without initialization through an
already-loaded anchor's defining loader, matching the old resolver's loadClass
behavior. Launch hints are matched in probe memory; only family/confidence is
returned. Raw JVM properties, command lines and paths are never persisted.

AgentOptions mapping (hex UTF-8 absolute path) + mappingHash (SHA-256) are a startup
boundary only. MappingPack hashes and parses the same bounded byte buffer. It
cannot silently fall back when the provided pack/hash is bad. GameBindings
constructs its registry with these options before resolve/freeze. Existing
registration methods remain intact; there is no live-registry update IPC.

Cache lives in AppLocalDataLocation/mapping-cache-v1. Immutable objects hold pack,
snapshot and digests; index.json atomically points at candidate/verified/previous.
QLockFile serializes publication. Failed/interrupted candidates never replace a
verified entry. Rollback swaps verified/previous for the last fingerprint and
only affects the next injection, which rechecks the runtime. Cache entries are
bound to the contract digest and analyzer revision. Runs retain JSONL/snapshots
for diagnosis. Mapping Console is a later consumer of these events.

The probe supports standard Attach (including Java 8 tools.jar) and the existing
NativeLoader fallback. Its fallback worker copies options before returning and
attaches its own daemon JNI thread; it never starts the main Agent or hooks.
No read protocol can freeze a third-party JVM across separate processes: the
second snapshot detects observed change; main Agent still performs normal JNI
resolution and immutable-cache publication afterward.

## Stage 5 — developer console and distribution
MappingEventModel retains 2,000 structured JSONL event rows; MappingService exposes events/progress/status/fingerprint/logPath. MappingConsole is opt-in from Settings or Ctrl+Shift+M. Rollback applies next injection; cancellation routes through OverlayManager. Standalone CLI usage and limitations are in `P/mapping/README.md`, installed to docs/mapping. Internal version v55.9.

## v55.6 capture diagnostics gate
Start at `P/mapping/analyzer/CaptureClient.h` and `P/mapping/SnapshotStream.h`.
`inspect --pid PID --lite` (alias inspect-lite) captures metadata only, automatically
selects the target runtime unless --java is supplied, and writes a streamed class
index with a separate metadata fingerprint domain. It does not call resolve.
CAPTURE_PATH exposes both helper outcomes; SNAPSHOT_STATS exposes actual sizes and
precisely scoped limits. No registry/Agent startup boundary changes in this stage.
The real Lunar lite gate passed on 2026-09-28; see the v55.7 stage below.
Tests: SnapshotStreamTests (>64 MiB aggregate, chunk Unicode/order/truncation/limits),
Test-CaptureDiagnostics.py, Run-MappingCapture.ps1 -Lite [-DisableAttach].

## v55.7 two-stage capture and Lunar SRG
`inspect --pid --pack` and both MappingService capture passes use lite →
selectDetailCandidates → inspect-detail. `select` and `inspect-detail` are also
standalone commands; select consumes a lite snapshot plus an optional verified
reference. The existing normalized-bytecode/call-graph acceptance algorithm is
unchanged. Metadata matches only expand the detail scope; they never grant mapping
confidence. Selected detail binds PID/creation time, loader instance and per-class
metadata digests. Scope metadata is part of its fingerprint.

ProbeProtocol.h defines tagged native startup I/O failures; CAPTURE_PATH includes
Win32 errors and the last probe phase. Requests travel through a bounded temporary
JSON file, keeping Attach arguments short. The worker owns a copy. Live fallback
works when jdk.attach is missing or Attach is disabled. Snapshot cache digests now
stream with no aggregate 64 MiB cap; analyzer proof revision is 4.

Default pack v2 preserves v1 and adds Lunar SRG using existing authored SRG symbols.
Default paths in Agent and controller move together; v1 remains installed. Real
Lunar 1.8.9 v2.22.42-2639 passed two-stage capture, required-member validation and
Agent ready/renderer active with clean detach. Test evidence and exact limits are
in P/tests/mapping/V55_7_VALIDATION.md. Tests add Test-TwoStage.py,
Run-MappingCapture.ps1 -Detail [-DisableAttach] and opt-in McOverlayLiveMappingSmoke.

The request-file protocol uses MappingProbe-v2.dll. Its versioned filename prevents
an older resident Probe DLL from being mistaken for the current protocol.


## v55.8 progress event consumption (historical)

Start at `P/src/MappingProgressController.h`, `MappingProgressModel.h`, then
`MappingServiceProgress.cpp` for event adaptation. QML receives three filter
models and reference/step properties. OverlayManager.mappingAttachRequested opens
the window; MappingService session-start resets late-cancelled presentation state
without reopening a hidden window. No controller action reaches Agent freeze or
MappingService.cancel. `stopMatching` stops presentation retry/progress scheduling;
mandatory preflight and final result delivery continue. No new matcher/capture
loop is introduced in this visualization-only stage.

Structured JSONL events: session-start, step(index/state/message), reference,
snapshot-update(fingerprint/classes), symbol-queued(symbol/logicalName/required),
symbol-started, symbol-progress, symbol-retry, symbol-failed, symbol-matched
(runtimeName/verified/confidence/evidence), complete(scope=mapping/source).
Analyzer subcommand complete is not whole-pipeline completion. Raw `symbol`
acceptance remains provisional; only the service's post-recheck receipt completes
rows. Existing dictionary validation now reports found aliases as runtimeMapping;
new cache proofs store optional symbol receipts, including automatic evidence.
Older verified cache proofs retain required-only display with explicit alias-set
provenance. Receipt read errors degrade the display, never the injection decision.

## v55.9 service-level dynamic generations

Start at `P/src/MappingService.h` / `MappingServiceDynamic.cpp`, then
`P/mapping/analyzer/Resolver.h`. Service public API adds matchingEnabled,
stopMatching(), resumeMatching(). Stop pauses future watch/retry only; cancel()
is whole-attach cancellation. Existing ready/failed and Agent freeze boundaries
remain unchanged. main.cpp wires progress-controller stop/resume request signals
to the service; closing the QML window only hides it.

prepare → initial lite/select/detail → exact cache or authored validation →
incremental resolve. An incomplete result persists accepted/unresolved state and
waits. QTimer schedules serialized lite capture with 2.5–30 s backoff; changed
relevant scopes debounce 750 ms. Watch lite does not hydrate authored classes.
Unchanged lite fingerprints skip detail; changed global fingerprints with unchanged
relevant class metadata/loader instances also skip detail. Selected detail then
revalidates retained proofs and resolves unresolved/affected symbols only.

Analyzer `select --allow-empty` supports an empty waiting scope and emits a
relevantFingerprint. `resolve --incremental [--state FILE]` emits stateVersion=1,
accepted bindings with bindingProof/confidence/evidence, unresolved and a provisional
draft pack. State binds source pack/contracts/reference, dictionary, PID and process
creation time. Proofs use normalized bytecode and references plus descriptor/access
metadata; enumeration order is immaterial. Incremental state cannot --write-pack.
Normal resolve's acceptance criteria and complete export remain unchanged.

Required completion → full independent live validation → final selected snapshot
and PID/creation/fingerprint check → verified upgrade/cache promotion/ready.
Final drift becomes a new generation and rechecks affected bindings, never a fatal
failure. ProbeProtocol::RuntimeChanged carries transient class/method/loader drift
as structured retryable failure and Analyzer exit 5; MappingProbe-v3.dll prevents
reuse of a resident v2 protocol. Non-drift capture failures retry three times before
capture is declared unavailable. No dynamic Agent registry replacement.

Events add snapshot-watch/unchanged/changed, retry-scheduled/started,
symbol-provisional-match/revalidated/invalidated and waiting-for-runtime-change.
Provisional symbol-matched rows migrate immediately but cannot authorize injection.
The model's isVerified role gates success; retained and verified upgrades do not
restart migration. Only service events retry/invalidate rows, not QML snapshot logic.

Tests: DynamicMappingServiceTests (100-symbol external subprocess through production
service), Test-Incremental.py (real Analyzer), MappingServiceTests,
MappingProgressTests, ControllerUiSmoke and existing capture/agent regressions.
Evidence and limitations: P/tests/mapping/V55_9_VALIDATION.md.

## v56.4 reusable cache and transaction (current)

Start at P/src/AttachTransaction.h, MappingService.h, mapping/cache/MappingCache.h,
and mapping/analyzer/Resolver.h. Shared Attach ownership covers capture, resolve,
validation and loading; typed ready carries the UUID. Cancellation invalidates the
owner/generation, stops timers and kills the Analyzer process tree through a Windows
job object. Old generations cannot emit ready or publish cache.

Cache v2 keys verified objects by mappingIdentity (required class/hierarchy metadata,
installed normalized method structure, family, Minecraft version, schema/contracts
and analyzer revision 5). PID/processStart, unrelated classes, enumeration order,
loader instance and captureScope.liteFingerprint are excluded. runtimeFingerprint
retains current class/loader continuity evidence for the transaction's final check;
normalized snapshot v2 excludes captureScope and launch hint duplication. Legacy v1
snapshots are verified under their original digest before normalization upgrade.
Legacy verified entries can be same-family references but cannot bypass live validation.

v56.5 fast path: verified pack/proof integrity and contracts check -> one compact
required-scope capture -> validate-cache (family, portable bindingIdentity,
exact required members/descriptors/staticness and loader coherence) -> process/start
and immutable pack digest recheck -> readyForTransaction. No selected-detail or second
lite/detail final capture runs on a hit. The capture double-reads required class
metadata and installed-content digests; directly consumed classes get content proof,
additional hierarchy classes get complete member metadata proof. Bytecode/constant
pool of consumed classes are hashed inside the
JVM and are not serialized, decoded into a graph, or matched against candidates.
bindingIdentity is portable across PID/start/loader-instance changes; runtimeBinding
pins the newly observed anchor + defining-loader type/instance for Agent JNI lookup.
lastVerified is only a cheap candidate hint, never authorization. Legacy PR #6 proofs
derive portable evidence offline from their integrity-checked verified source, then
validate the current compact capture and atomically publish a new proof. No live
detail is needed for this one-time upgrade. Mixin annotation session UUIDs and their
synthetic lambda nonce are normalized in proof material; exact required member names
are still checked against the unmodified metadata and again through Agent JNI.
The installed-pool proof keeps all entries and each instruction's index/value,
allowing unused generated overpass constants to reorder without hiding changes to
used constants or raw method bytes. validate-cache requests bindingOnly identity,
avoiding construction of unused historical metadata/structure fingerprints.
Incomplete cold-start required classes can be loaded without initialization through
the cached pack's anchor loader, then the required scope is checked again. Miss or
failed live evidence enters automatic matching; an authored bootstrap is independently
validated first when no reusable candidate exists. The known-class warmup pass remains
scoped; broad structural inventory is only needed if authored evidence still fails.
Reference order: exact stable identity, same family/version, same family, explicit
Vanilla base/version, none. lastVerified is not reference authority.

Watch uses 2.5--5 s backoff. Stable ambiguity pauses automatic polling; missing classes
continue watching. Detail reuse partitions unchanged classes by metadata and the
same PID/start/loader instance, captures changed/new affected classes, then merges
and rechecks the selected scope. The final pass never reuses captured detail.
MappingProbe-v13.dll is the resident protocol boundary; Standard Attach unsupported
is remembered for PID/processStart, selecting NativeLoader on later captures/loading.

Console events include TRANSACTION_BEGIN/CANCEL/COMMIT, CACHE_LOOKUP (cacheKey,
mappingIdentity, hit/reason), CACHE_PROMOTE, REFERENCE_SELECTION (both families and
identities/reason), CAPTURE_TRANSPORT_SELECTED, STAGE_PERFORMANCE and ATTACH_PERFORMANCE.
Totals include Analyzer/helper subprocess counts, probe/resolver JVMTI calls, resolver
JNI calls, transported bytes and JVM-returned bytecode/constant-pool bytes (both reads).
COMMIT requires authenticated BINDING_READY plus renderer readiness;
MappingVerified alone cannot claim an injected active session.

Tests: TransactionCacheTests executes the real Analyzer/Resolver/validator against
full-schema fixtures with only capture transport substituted, covering A--K.
ControllerResponsivenessTests covers old ready suppression, process switch and Active
selection independence. LiveMappingSmoke runs two real attach/detach cycles with a
persistent cache; ARCVEIL_LIVE_CACHE/CYCLES/SCENARIO support independent restart runs.
LUNAR_ACCEPTANCE includes cacheHit, autoResolveCalls, detailCaptureCalls, totalAttachMs,
stages/counters, process identity, binding profile/state and renderer readiness.
Evidence and limits: P/tests/mapping/V56_5_VALIDATION.md.

Fast candidate/known-pack discovery hashes pack/proof only, avoiding synchronous
reads of every historical snapshot. Full source snapshot integrity is checked only
for the chosen structural reference (trying the next ranked reference on corruption).
Current live validation remains mandatory for every candidate. runtimeFingerprint is
also exposed explicitly as a Qt property and JSONL diagnostic alias.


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


## v56.8 Lunar update recovery

Start at `MappingServiceDynamic.cpp::fallbackFromCache/choosePack` and
`resumeMatching`, plus `src/BuildInfo.h`. A failed compact installed-content proof
only disables cache candidates for that transaction. A fresh selected snapshot
must independently validate the current authored dictionary before structural
migration; an authored success still requires fresh final capture, process/start
and fingerprint continuity, then atomic proof publication. Cache rejection alone
is not evidence that names/descriptors changed. No confidence or required-binding
rule was relaxed.

Manual Resume schedules an immediate Refresh generation: lite -> select -> fresh
detail, bypassing metadata equality skips and detail reuse. A queued Resume survives
an in-flight ambiguous result and retryable capture drift. Identical insufficient
evidence pauses again; missing classes continue the bounded watch. Final validation
and fresh final capture still gate ready. Resolver symbol reasons distinguish
unsupported dynamic bootstrap evidence, structure, incoming-reference, loader and
hierarchy rejection; unresolved state classifications remain compatible.

`AUTHORED_REVALIDATE` reports cache-proof recovery. All service JSONL events carry
`internalVersion` from BuildInfo; `MappingService.internalVersion` is the read-only
Qt display property shared by the three version labels. See
`P/tests/mapping/V56_8_VALIDATION.md`, Test-LunarForge.py and the recorded metadata
fixture for exact evidence and offline/live verification limits.

## v56.9 versioned authored contracts

Start at `mapping/analyzer/Resolver::contractsForPack`, `CaptureClient.cpp`,
`main.cpp::identify`, and `MappingServiceDynamic::writeIdentityCatalog/activeContractDigest`.
contracts-v2.json selects unchanged standalone 1.8.9 or new 1.20.1 contract by the
pack's exact gameVersion. The separate vanilla-1.20.1.json is official-artifact
derived and offline checked; it has no authority before current live verification.
The identity catalog now contains only installed supported authored packs; see
v56.9.2 below. Independent version/brand evidence in the exact defining loader
establishes the environment before Mapping selection. Class/API-name candidates
are diagnostic and cannot establish actual version or family. The modern Agent
also checks its actual version before BINDING_READY.
Family evidence is detected independently of provider support, so Forge/Lunar
cannot silently become Vanilla. Modern non-Vanilla is unsupported in this release.
Semantically unchanged sub-contracts keep their original standalone byte digest,
preserving legacy cache keys; changed sub-contracts invalidate previous proofs.
Cache format, confidence, final check and v56.8 recovery rules are unchanged.
See [audit](../MINECRAFT_1_20_REVIEW.md), generator/provenance and V56_9_VALIDATION.

## v56.9.2 unified, demand-scoped Snapshot validation

Start at `P/mapping/analyzer/CaptureClient.h::planCaptureRequest/captureRequestStats`,
then `main.cpp`'s `inspect --plan-capture` and
`P/src/MappingServiceDynamic.cpp::runtimeScopeArguments/beginAuthoredValidation/beginStructuralFallback`.
The four `--capture-tier` values define one Probe/Analyzer pipeline:

| Tier | Current scope and authority |
| --- | --- |
| `detection` | Fixed supported environment anchors, loader identity and independent audited version/brand receipts. Emits anchor stubs with no API fields, methods or hierarchy; no authored warmup, bytecode or constant pool. Cache history is not read into the request. |
| `vanilla-validation` | One selected exact-version authored dictionary's required classes/members and hierarchy, in the detected live loader. Metadata only, followed by a fresh independent validation; no automatic structural matching. |
| `modded-validation` | One compatible Cache or authored dictionary at a time, with exact descriptors/hierarchy and compact installed-code proof. Code/pool are hashed in the target JVM, not transported as structural graphs. Authored recovery uses a second independent capture. |
| `structural` | Broad metadata inventory and selected structural detail only after verified non-Vanilla existing mappings fail. Existing reference, confidence, provisional/export and final recheck gates remain mandatory. |

`Cache::knownPacks()` is offline history enumeration, not an environment catalog.
`writeIdentityCatalog()` writes only the two installed supported pack paths.
`identity-packs` remains an offline identity-candidate input, but never expands a
Probe request. `liteClasses`, runtime anchors and warmup classes are deduplicated;
warmup is merged by anchor and restricted to the selected mapping. Cache candidates
are queried only after actual version/family detection. Recovery order remains
Cache -> installed authored -> compatible same-version mapping -> Automatic Resolver.
Unknown cannot inherit a family from provider priority; foreign-loader family
markers cannot overwrite current-loader brand evidence. Conflicting Vanilla/foreign
modified-client evidence remains conservative Unknown.

The v56.9.2 native resident protocol was `MappingProbe-v16.dll`, preventing reuse of an old
resident Probe that lacks tier semantics. `ProbeProtocol.h::probeRequestBytes`
remains 32768. `CAPTURE_REQUEST` reports actual request bytes, section sizes,
requested class/anchor/hint/warmup counts and transport before enforcing that cap.
`SNAPSHOT_STATS` reports capture tier, emitted classes/members, warmup work, Probe
duration and transported/JVMTI bytecode/pool bytes. A deterministic request-size
failure terminates instead of retrying an unchanged oversized request.

All success paths continue through Mapping Validation -> transaction-owned
Verified Runtime Context -> VersionAdapter -> normal Agent loading. MappingVerified
does not imply Agent/Renderer Ready or Active. Only genuine fallback/diagnosis emits
the automatic `mapping-fallback` presentation event; successful known mappings remain
silent. See [review and measured tiers](../V56_9_2_SNAPSHOT_REVIEW.md),
`P/tests/mapping/ModernMappingServiceTests.cpp`, `Test-RuntimeDetection.py`,
`Test-CaptureRequestStress.py` and `TransactionCacheTests.cpp` for separately scoped
synthetic, recorded Snapshot and real-runtime evidence.

## v56.9.3: bounded identity recovery and audited legacy binding

The resident protocol is now `MappingProbe-v17.dll`. Start at
`MappingProbe.cpp::readRuntimeEvidence`, `Resolver.cpp::identifyRuntime`,
`MappingServiceDynamic.cpp::captureCandidateVersionEvidence` and
`CaptureClient.h::CaptureScopeUnavailable`.
Per-source version attempts expose exact failure reasons. An unusable resource
id cannot mask a valid same-loader legacy version; conflicting exact versions
still reject. A narrowly audited Lunar release brand requires strong Lunar
evidence in that same loader and never supplies a Minecraft version.

Without independent version evidence, a known modified family with one trusted
candidate loader may request one additional Detection capture using at most two
audited `--evidence-candidates` versions and the exact runtime loader pin.
For legacy 1.8.9 the bounded fallback checks the audited Realms holder's semantic
static String value and protocol/tick discriminators; it does not guess game API
member names. Unproven/conflicting version, family or loader still cannot reach
Mapping verification or Ready. Candidate scope is never identity authority.
The evidence options persist into subsequent independent captures.

A complete validation-tier response with zero candidate API classes emits exit
6 / `candidate-scope-unavailable` and target PID/start. Only an initial authored
candidate with matching process identity may advance to the next dictionary;
final validation and incomplete captures remain fail-closed.

The 1.8.9 Vanilla/Lunar Notch `syncCurrentPlayItem` name is corrected from `j`
to official `n()V`. `authoredMappingAuditRevision` in the legacy contract forces
old 1.8.9 Cache proofs to miss and revalidate; the 1.20.1 sub-contract is unchanged.
Validation strength, tier sizes and successful silent UI behavior are retained.
`recordGameplayDiagnostic` appends authenticated, current-owner gameplay receipts
to the existing transaction log without changing Mapping/Agent Ready state.
See [root causes](../V56_9_3_ROOT_CAUSES.md) and
[validation](../../../Mc_Injector-master/tests/mapping/V56_9_3_VALIDATION.md).

## v56.9.9 Lunar preview builds

`Resolver.cpp::auditedLunarBrand` recognizes release builds and seven-character
lowercase hex revisions on the canary and feature channels, optionally followed
by the exact Forge suffix. A modified brand still requires strong Lunar evidence
from the verified defining loader. Version, member and final checks are unchanged.
The `lunar-forge-authored` scenario in `LiveMappingSmoke.cpp` checks independent
SRG validation on each attach. The default repeated cache scenario still requires
a hit. See [validation](../../../Mc_Injector-master/tests/mapping/V56_9_9_VALIDATION.md).

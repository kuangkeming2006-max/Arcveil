# v56.9.8 — Smart Hotbar compatibility and transaction cleanup

The Windows Release build used Qt 6.10.1, MinGW 13.1 x64 and JDK 21.0.10.

## Upgrade and settings

An isolated native QSettings check wrote the v2 DWORD 4026577315, closed the
settings object and read it back as Int -268389981. The production settings
codec returned `v3:1879048193:1:2:3:4:5:0:0:0:0`. All nine assignments and
four flags matched. The temporary registry key was removed. Controller tests
also covered named profiles, reload, v1 input, unsigned v2 input, malformed
text and overflow. A setting previously overwritten with zero requires a
saved copy for recovery.

## Local results

| Check | Result |
| --- | --- |
| McOverlayControllerResponsivenessTests | Passed, including profile migration and IPC |
| McOverlayAimControlTests | 70,346 passed |
| McOverlayAimTargetPolicyTests | 2,202 passed |
| McOverlayAttackPolicyTransactionTests | 70 passed, including cancellation and late callbacks |
| McOverlayCombatTargetValidationTests | 3,536 passed using JNI doubles |
| McOverlayRegressionPolicyTests | 215 passed, including resolver and capability source checks |
| McOverlayRendererTests | 5,954 passed |
| Historical ESP comparison | All 324 observations matched commit `863b92b`. The known v56.9.5 regression triggered 172 failures as expected |
| Run-OpenGlJvmSmoke.ps1 | Passed in unified, split-thread and core-profile modes with canonical v3 receipts for numeric inputs |
| Packaged Arcveil --smoke-test | Exit 0 with development paths removed and the bundled Java runtime present |

## Coverage limits

The private JVM exercises configuration acknowledgement and rendering with
synthetic input. Optional armor lookup failure and shared inventory binding
ownership are covered by source checks. A live Minecraft client was not run.
On a legacy client with missing armor mappings, verify that shortcuts still
select items when item IDs resolve. Without stack counts, selection should
remain available and refill should stay off. Without item IDs, the Items
diagnostic bit should be set and normal hotbar keys should remain available.

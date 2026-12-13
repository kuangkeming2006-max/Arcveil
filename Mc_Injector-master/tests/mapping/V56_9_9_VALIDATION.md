# v56.9.9 Lunar preview compatibility

Windows x64 Release, Qt 6.10.1, MinGW 13.1 and JDK 21.0.10.

## Reproduction and scope

Both unmodified detection snapshots identified Minecraft 1.8.9. The previous
Analyzer returned family Unknown and an empty pack for the Lunar canary and
feature builds. The fixed Analyzer selected Lunar and the 1.8.9 pack for both.
Only the canary build was tested in a running client.

The parser accepts a seven-character lowercase hexadecimal revision followed by
`/canary` or `/feature/<name>`. The optional Forge suffix remains exact. The
existing 64-byte limit, same-loader marker threshold, independent Minecraft
version evidence and final binding checks still apply.

## Results

| Check | Result |
| --- | --- |
| Test-RuntimeDetection.py | 248 checks passed, including malformed channels, weak or unscoped markers, mixed brands, missing version and SRG metadata |
| Test-LunarForge.py | Recorded 70-class hierarchy passed exact SRG validation and negative cases |
| MappingAnalyzerTests and MappingBoundaryTests | 24 and 32 checks passed |
| Test-Resolver.py and TransactionCacheTests | Resolver fixtures passed and 32 transaction checks passed |
| Packaged controller | UI smoke test exited 0 with development tools removed from PATH |

## Single-player verification

The first two-cycle run reached Active twice and then returned 1 because the
default scenario requires a second-cycle structural cache hit. The authored
path intentionally does not promote compact proofs as structural references.
The existing cache scenario retains that assertion.

The separate `lunar-forge-authored` scenario passed two attach and detach
cycles on Lunar 1.8.9 Canary with distinct transactions. Both independently
verified the same installed bindings across first and final captures, selected
`minecraft-1.8.9-lunar-srg`, reported ready with the renderer active and
detached cleanly. Neither cycle promoted or hit structural cache, ran automatic
resolution or requested structural detail. No multiplayer server was joined.
This verifies loading and rendering in that session. Gameplay features and
other Lunar builds were not exercised live.

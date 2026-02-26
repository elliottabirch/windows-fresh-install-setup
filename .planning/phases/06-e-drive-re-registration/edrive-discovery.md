# E: Drive App Discovery

**Source:** `ls E:\Utilities` (2026-02-24)
**Purpose:** Mark which apps to register and what they need

Mark each with:

- **Y** = Include in edrive config
- **N** = Skip (not needed on fresh install)

For included apps, mark what registration they need:

- **M** = Start Menu shortcut (searchable in Start Menu)
- **P** = PATH (launch from terminal — for CLI tools)
- **S** = Startup (auto-start on boot)
- **D** = Defender exclusion (false positive prevention)

Example: `- [Y] FanControl — M, S, D`

## Active Apps

- [ y] Awakened POE Trade — `M`
- [ y] Cinebench — `M`
- [ y] Core Temp — `M, D`
- [ y] CSV2QFX — `M`
- [ y] darktable — `M`
- [ y] DBeaver — `M`
- [ y] DupeGuru — `M`
- [ y] Exilence Next — `M`
- [ y] FanControl — `M, S, D`
- [ y] HWiNFO64 — `M, D`
- [ y] imatch6 — `M`
- [ y] LiveSplit — `M`
- [ y] MSI Afterburner — `M, D`
- [ y] obs-studio — `M`
- [ y] Path of Building Community — `M`
- [ y] RivaTuner Statistics Server — `M, D`
- [ y] sound_blaster — `M`

## Likely Old / Skip

- [ n] Daedalus Mainnet — `(Cardano wallet)`
- [ n] POE Trading Bot — `(?)`
- [ n] POE-TradeMacro-2.16.0 — `(older POE tool, replaced by Awakened?)`
- [ n] Sylvanas — `(?)`
- [ n] Sylvanas-bare (x3 copies) — `(?)`
- [ n] simc-\* — `(SimulationCraft, outdated build?)`
- [ n] ext*rotation*\*.zip — `(WoW rotation zips, not apps)`
- [ n] zip-directories.\* — `(utility scripts)`

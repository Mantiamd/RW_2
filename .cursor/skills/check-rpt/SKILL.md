---
name: check-rpt
description: Reads the newest Arma 3 RPT log and reports RW_2 script errors, warnings and RW Test mission results. Use when the user says "check the RPT", "check the log", "what went wrong in game", or asks for test results.
---

# Check the RPT

## Steps

1. Run the summary script from the repo root:

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\rpt.ps1
   ```

   - Dedicated server session: add `-Path <server -profiles folder>`; ask the user for it if unknown.
   - Need passing spawns and checks too: add `-ShowPass`.

2. Check the log is current. Compare "Last written" with the user's description of the session and with the modification time of the files changed in this chat. If the log is older than the latest change, say so before interpreting anything; the user may have tested an old build or the game may write logs elsewhere (`-noLogs`, `-profiles`).

3. Script errors. For each one:
   - Map the game path to the repo: `\rw_core\functions\fn_x.sqf` is `addons/rw_core/functions/fn_x.sqf`. Mission paths ending in `RW_Test.rtbf_tien_giang\rwt\functions\fn_x.sqf` are `missions/RW_Test.rtbf_tien_giang/rwt/functions/fn_x.sqf`.
   - Read the reported line and the code around it. The "Error position" text marks where the engine stopped.
   - Explain the likely cause in plain terms. Errors from other mods (paths not in `\rw_core` or the RW Test mission) are listed briefly and not investigated unless asked.

4. RW Core warnings. Report them separately from errors. They usually mean a mission setup or import file problem, not a code bug; say which module or setting each one points at.

5. Engine warnings. Mention only ones that plausibly relate to RW_2 (for example missing classes named in module settings).

6. RW Test mission results (lines starting with `RWT`, written by `missions/RW_Test.rtbf_tien_giang`):
   - `RWT CHECK`: the health check. Give its summary line first. For a FAIL say what is missing: an RW function that did not compile, an instruction type with no handler, a module missing from `mission.sqm`, an unknown classname or an invalid grid in `rwt/catalog.txt`.
   - `RWT PASS spawn` / `RWT WARN spawn`: one line per spawn from the menu. For a WARN, pair it with the `RW Core:` warnings logged just before it and say whether the catalog entry or the system's code looks wrong.
   - `RWT SMOKE`: the smoke test summary and the entries that warned.
   - `RWT MARK` and `RWT REPORT`: the tester's own verdicts. List the FAIL verdicts.
   - `RWT FAIL`: the mission itself could not do something (catalog unreadable, a prop not created).

7. Suggest fixes, but do not edit code unless the user asks.

## Notes

- Script edits reach the game without a rebuild only when the junctions from `tools\dev-link.ps1` exist and Arma was started with `-filePatching`. `config.cpp` changes always need `tools\build.ps1` and a game restart.
- The RW Test mission is linked into the profile's missions folder by `tools\dev-link.ps1`. It runs its health check at start; spawns, marks and reports come from its ACE menu (RW Test).

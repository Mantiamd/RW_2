---
name: check-rpt
description: Reads the newest Arma 3 RPT log and reports RW_2 script errors, warnings and unit test results. Use when the user says "check the RPT", "check the log", "what went wrong in game", or asks for unit test results.
---

# Check the RPT

## Steps

1. Run the summary script from the repo root:

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\rpt.ps1
   ```

   - Dedicated server session: add `-Path <server -profiles folder>`; ask the user for it if unknown.
   - Need passing tests too: add `-ShowPass`.

2. Check the log is current. Compare "Last written" with the user's description of the session and with the modification time of the files changed in this chat. If the log is older than the latest change, say so before interpreting anything; the user may have tested an old build or the game may write logs elsewhere (`-noLogs`, `-profiles`).

3. Script errors. For each one:
   - Map the game path to the repo: `\rw_core\functions\fn_x.sqf` is `addons/rw_core/functions/fn_x.sqf`, `\rw_tests\...` is `tests/...`.
   - Read the reported line and the code around it. The "Error position" text marks where the engine stopped.
   - Explain the likely cause in plain terms. Errors from other mods (paths not starting with `\rw_core` or `\rw_tests`) are listed briefly and not investigated unless asked.

4. RW Core warnings. Report them separately from errors. They usually mean a mission setup or import file problem, not a code bug; say which module or setting each one points at.

5. Engine warnings. Mention only ones that plausibly relate to RW_2 (for example missing classes named in module settings).

6. Unit test results (lines starting with `RW Test`, written by `tests/run.sqf`):
   - Give the summary line first. If there is no summary, the run did not finish: look for a script error in a `\rw_tests\` file.
   - For each FAIL, read the case in `tests/test_<file>.sqf` and the function under test, and say whether the function or the expected value looks wrong.

7. Suggest fixes, but do not edit code unless the user asks.

## Notes

- Script edits reach the game without a rebuild only when the junctions from `tools\dev-link.ps1` exist and Arma was started with `-filePatching`. `config.cpp` changes always need `tools\build.ps1` and a game restart.
- Tests run from the debug console with `[] execVM "\rw_tests\run.sqf";` in an empty mission.

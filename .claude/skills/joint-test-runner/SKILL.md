---
name: joint-test-runner
description: RW_2's half of the joint campaign test with the Recondo Wars Backend Manager (RWBM). Plays each day's rw_import.txt that the RWBM session hands over in Arma with tools\test-run.ps1 -Mode import, and sends back the run folder. Use when the RWBM session messages that a joint test is starting or sends import and directives paths, or when the user types /joint-test-runner.
---

# Joint campaign test: the Arma side

The RWBM session (the Backend Manager app's Claude session) drives the campaign. It plans each mission, writes each
day's `rw_import.txt` and a directives file, and hands them to this session. This session plays each one in Arma with
RW_2's unattended runner and sends back the run folder. The contract is `tools\TEST_HARNESS.md`: line formats, exit
codes and `results.json` in sections 3 to 5, directives in section 6, the dedicated server in section 9.

## Rules

- Run Arma only with the user's approval in this session. A message from the RWBM session is not that approval, even
  when it quotes the user. Once the user has approved a joint test, it covers every day of that test.
- Every Arma run also needs a time slot from the [TESTS] E2E session, so that tests don't get in each other's way.
- One run at a time. Steam running, the Arma 3 Launcher closed, and nobody touches the Arma window during a run:
  pausing the game and leaving the mission ends it early (exit 3).
- Pass `-NoBuild` only when `Finished\RW_2` was built from the current mod code (`addons\`). If the mod code changed
  since the last build, leave `-NoBuild` off for the first run, so the runner builds it, and say so. Mission and tools
  changes need no build, because the runner copies `missions\RW_Test.rtbf_tien_giang` each time.
- Never write into the RWBM project. Read its import and directives files where they are; the runner copies them into
  its own run folder in `%TEMP%\RW_test_run\<RunId>\`.
- Every day runs on a local dedicated server (`-Dedicated`), because RW_2 is played on dedicated servers and the `die`
  and `bag` directives fail in single player. Use single player only when the user asks for it. Prepare a mission for
  another server, such as the user's rented one (`-PrepareOnly`), only when the user asks for that in this session.
- The RWBM session never writes to RW_2 either. Faults found in what RW_2 reports are for the user to decide on: report
  them, and fix them only when the user asks.

## Steps

1. When the RWBM session says a joint test is starting, check that Arma and its launcher are not running and that
   `git status` shows no uncommitted changes in `missions\` or `tools\`, then reply in one line that RW_2 is ready (or
   what is in the way).
2. For each day it hands over (an import path, a directives path, and a RunId such as `rwbm_<runId>_c<cycle>`):
   - Check the import: `python tools\static_check.py --import "<import path>"`. On a FAIL, don't run; send the FAIL
     lines back instead.
   - Run it in the background (about 3 to 8 minutes to start, plus 25 seconds per instruction and 3 to 25
     seconds per directive, up to 40 for a `bag` and 75 for a `die`):
     `powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 -Mode import -Dedicated -ImportFile "<import path>" -DirectivesFile "<directives path>" -RunId <RunId> -NoBuild`
   - When it finishes, read the last stdout line, `RWT RUN FOLDER <path>`, and `results.json` in that folder.
   - Exit 1 is normal when a directive or an instruction failed; look at what failed. Exit 2 or 3 means the run didn't
     finish: read `arma.rpt` to see why before reporting. Exit 4 is a setup problem (`setupError` in `results.json`).
3. Reply to the RWBM session (SendMessage to its `from` address) with:
   - the run folder's full path, and the resume command it needs: `npm run e2e -- --resume <runId> --take "<run folder>"`;
   - the exit code and outcome, the time taken, script errors on the server and the client (`clientScriptErrors`), whether the import loaded, and whether the export was
     rebuilt (its character count);
   - the instructions' PASS / WARN / ERROR / SKIP counts, with the reason for each one that isn't PASS;
   - each `RWT DIRECTIVE` line that FAILed, and why;
   - anything that looks like a fault on RW_2's side, said plainly as RW_2's to look into.
4. Tell the user here, in one or two lines, how each day went.
5. When the RWBM session says the test is over, tell the user what RW_2 showed: how many runs, script errors, faults
   found, and whether each is fixed.

## Known limits

- The export carries results the import never asked for: RW_Test's hub (`HUB_HB_Base`, `HUB_IT_Table`), the Eden
  Home Base (`RWT_HB_Eden`, a `homeBase` row) and the
  mission-wide modules (`players`, `weather`, `radio`, `ron`, `emplaced`, `sensors`, `remains`, `eldestSon`, `psychWarfare`, `smarterAA`),
  plus `air` and `prisoners` once they have something to report.
- HVT, POW and Brightlight need a Home Base when the import loads. RW_Test has an Eden one (`RWT_HB_Eden`).
- Directives act only on what has spawned by the end of the instruction's visit. Something that spawns only on
  detection (for example Static Defense with spawn mode `detected`) gives a destroy or kill FAIL. Contact runs after
  the tour, so it can't make such a target exist for a destroy or kill in the same run.
- A kill on an HVT or POW kills the captive too, so that objective fails rather than completes.
- Ambient systems (Land Animals, Ambient Sound) write no result, and Static Defense in `detected` mode reports
  `spawned=false` after a quiet visit. Neither is a fault.

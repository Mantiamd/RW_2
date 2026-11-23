/*
    Runs every RW unit test and logs the results to the RPT. Start it from the debug console:
        [] execVM "\rw_tests\run.sqf";
    Needs the junctions from tools\dev-link.ps1 and Arma started with -filePatching. Run it in an empty mission
    (VR is fine): warnings from any RW module running at the same time would be captured by the tests.
*/

// Add each new tests\test_<name>.sqf here.
private _files = ["parseList", "pairsToHashMap", "simplifyPath", "rnParseTypes", "grid", "fpParseSettings", "contacts", "claimId", "parseComposition", "dsParseSettings", "dcParseSettings", "dcCut", "cgBuild", "parseCargo", "hvParseSettings", "pwParseSettings", "psParseSettings", "sdParseSettings", "intelDropSettings", "itParseSettings", "cpParseSettings", "goParseSettings", "aaParseSettings", "iaParseSettings", "iaIgnorable", "esParseSettings", "esCounts", "pyParseSettings", "pyFactor", "pyCounts", "wtParseSettings", "phParseSettings", "ssParseSettings", "srParseSettings", "blParseSettings", "objectiveSmellSettings", "trParseSettings", "trDirection", "rfParseSettings", "rfPos", "mqParseSettings", "inArea", "hbContains", "hbParseSettings", "wxParseSettings", "drParseSettings", "jpParseSettings", "azParseSettings", "spParseSettings", "rdParseSettings", "asParseSettings", "scParseSettings", "acParseSettings", "bcParseSettings", "bcSiteSettings", "sbParseSettings", "biIndex", "fiIndex", "kcParseSettings", "ppParseSettings", "ppMatch", "emParseSettings", "ctParseSettings", "miBundle", "caParseSettings", "caHelpers", "waSites", "laPick", "laParseSettings", "btParseSettings", "btPoint", "btSiteSettings", "btSplit", "naParseSettings", "naSlots", "wyParseSettings", "wyReach", "wySlots", "brParseSettings", "mmParseSettings", "mmSite", "cdParseSettings", "lrStages", "lrAlong", "lrAdvance"];

RW_test_pass = 0;
RW_test_fail = 0;
RW_test_warnings = [];

RW_test_fnc_check = {
    params ["_name", "_actual", "_expected"];
    if (!isNil "_actual" && {_actual isEqualTo _expected}) then {
        RW_test_pass = RW_test_pass + 1;
        diag_log format ["RW Test PASS %1: %2", RW_test_file, _name];
    } else {
        RW_test_fail = RW_test_fail + 1;
        diag_log format ["RW Test FAIL %1: %2 | expected %3 got %4", RW_test_file, _name, _expected, if (isNil "_actual") then { "nil" } else { _actual }];
    };
};

// Returns the warnings captured since the last call, so each case only sees its own.
RW_test_fnc_takeWarnings = {
    private _taken = RW_test_warnings;
    RW_test_warnings = [];
    _taken
};

diag_log format ["RW Test start on %1 (worldSize %2)", worldName, worldSize];

{
    RW_test_file = _x;
    RW_test_warnings = [];
    call compile preprocessFileLineNumbers format ["\rw_tests\test_%1.sqf", _x];
} forEach _files;

// Warnings go back to chat once the run is over.
RW_test_warnings = nil;

private _summary = format ["RW Test summary: %1 passed, %2 failed", RW_test_pass, RW_test_fail];
diag_log _summary;
systemChat _summary;

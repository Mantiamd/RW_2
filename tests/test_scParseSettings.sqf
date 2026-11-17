private _open = [false, false, false, false, false, false];
private _s = [createHashMap] call RW_fnc_scParseSettings;
["defaults", ["east", "west", "independent", "civilian"] apply { (_s get "text") get _x }, [_open, _open, _open, _open]] call RW_test_fnc_check;
["marker and voice defaults", [(_s get "markers") get "west", (_s get "voice") get "civilian"], [_open, _open]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["textEastAll", true],
    ["textEastGlobal", false],
    ["textWestSide", true],
    ["markersWestSide", true],
    ["voiceWestSide", true]
]] call RW_fnc_scParseSettings;
["disable all overrides the individual boxes", (_s get "text") get "east", [true, true, true, true, true, true]] call RW_test_fnc_check;
["west side text only", (_s get "text") get "west", [false, true, false, false, false, false]] call RW_test_fnc_check;
["west side markers", (_s get "markers") get "west", [false, true, false, false, false, false]] call RW_test_fnc_check;
["west side voice", (_s get "voice") get "west", [false, true, false, false, false, false]] call RW_test_fnc_check;
["other sides stay open", (_s get "text") get "independent", _open] call RW_test_fnc_check;
["disable all does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["textEastGlobal", "yes"]]] call RW_fnc_scParseSettings;
["bad type uses the default", ((_s get "text") get "east") select 0, false] call RW_test_fnc_check;
["bad type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

// Vanilla classes of each kind, so these cases need no other mods.
private _r = [["arifle_MX_F", "30Rnd_65x39_caseless_mag", "B_AssaultPack_khk", "FirstAidKit", "G_Shades_Black"], "test"] call RW_fnc_parseCargo;
["each kind is recognised", _r, [
    ["arifle_MX_F", "weapon"], ["30Rnd_65x39_caseless_mag", "magazine"], ["B_AssaultPack_khk", "backpack"],
    ["FirstAidKit", "item"], ["G_Shades_Black", "item"]
]] call RW_test_fnc_check;
["valid cargo does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_r = [["FirstAidKit", "FirstAidKit"], "test"] call RW_fnc_parseCargo;
["a repeated classname is kept each time", count _r, 2] call RW_test_fnc_check;

_r = [["FirstAidKit", "not_a_class", "B_Soldier_F"], "test"] call RW_fnc_parseCargo;
["classes that are not cargo are dropped", _r, [["FirstAidKit", "item"]]] call RW_test_fnc_check;
["each dropped class warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

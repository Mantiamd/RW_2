// The registry is mission-wide, so it is set aside for these cases and put back afterwards.
private _saved = missionNamespace getVariable "RW_core_ids";
RW_core_ids = nil;

["a free ID is claimed", ["T_1", "Test"] call RW_fnc_claimId, true] call RW_test_fnc_check;
["claiming a free ID does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["a taken ID is refused", ["T_1", "Other"] call RW_fnc_claimId, false] call RW_test_fnc_check;
["a taken ID warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a different ID is claimed", ["T_2", "Other"] call RW_fnc_claimId, true] call RW_test_fnc_check;

if (isNil "_saved") then { RW_core_ids = nil } else { RW_core_ids = _saved };

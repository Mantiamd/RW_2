// Box_East_Ammo_F is vanilla, so these cases need no other mods. Positions are not resolved, so any grid text works.
private _fnc_parse = { [_this, "test"] call RW_fnc_lrStages };
private _fnc_fails = { isNil { [_this, "test"] call RW_fnc_lrStages } };

private _boatIn = [["type", "boat"]];
private _stash = [["type", "stash"], ["grid", "00880304"]];
private _carry = [["type", "carry"]];
private _truck = [["type", "truck"]];
private _drop = [["type", "drop"], ["grid", "01200410"]];
private _truckOut = [["type", "truck"]];

private _s = [_boatIn, _stash, _carry + [["to", "00950330"]], _truck, _drop, _truckOut] call _fnc_parse;
["the reference chain parses", count _s, 6] call RW_test_fnc_check;
["it does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["kinds and numbers are set", _s apply { [_x get "kind", _x get "number"] },
    [["leg", 1], ["point", 2], ["leg", 3], ["leg", 4], ["point", 5], ["leg", 6]]] call RW_test_fnc_check;
["the first leg starts at edge", (_s select 0) get "from", "edge"] call RW_test_fnc_check;
["the last leg ends at edge", (_s select 5) get "to", "edge"] call RW_test_fnc_check;
["two legs share the handoff", [(_s select 2) get "to", (_s select 3) get "from"], ["00950330", "00950330"]] call RW_test_fnc_check;
["a drop takes the default wait time", (_s select 4) get "waitTime", 120] call RW_test_fnc_check;
["a stash without a composition has none", (_s select 1) get "composition", []] call RW_test_fnc_check;

_s = [_truck, _drop, [["type", "truck"], ["from", "00950330"]]] call _fnc_parse;
["the handoff written as from is ignored next to a point", (_s select 2) get "from", ""] call RW_test_fnc_check;
["ignoring it warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_truck, _carry + [["from", "00950330"]], _drop, _truckOut] call _fnc_parse;
["a handoff written on the second leg is shared", [(_s select 0) get "to", (_s select 1) get "from"], ["00950330", "00950330"]] call RW_test_fnc_check;

_s = [_truck + [["from", "Edge"]], [["type", "drop"], ["grid", "01200410"], ["waitTime", 30]], _truckOut] call _fnc_parse;
["edge is matched in any case", (_s select 0) get "from", "edge"] call RW_test_fnc_check;
["a drop keeps its own wait time", (_s select 1) get "waitTime", 30] call RW_test_fnc_check;

private _text = str [_truck, [["type", "Stash"], ["grid", "00880304"], ["composition", [["Box_East_Ammo_F", [0, 0, 0], 0]]]], _carry, _drop, _truckOut];
_s = _text call _fnc_parse;
["the paste field text parses", count _s, 5] call RW_test_fnc_check;
["types are lowercased", (_s select 1) get "type", "stash"] call RW_test_fnc_check;
["a stash keeps its composition", (_s select 1) get "composition", [["Box_East_Ammo_F", [0, 0, 0], 0, false]]] call RW_test_fnc_check;
["valid chains do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["no stages skips the route", [] call _fnc_fails, true] call RW_test_fnc_check;
["an unknown type skips the route", [_truck, [["type", "plane"]], _drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["starting with a point skips the route", [_drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["ending with a carry skips the route", [_truck, _drop, _carry] call _fnc_fails, true] call RW_test_fnc_check;
["no drop skips the route", [_boatIn, _stash, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["two points in a row skip the route", [_truck, _drop, _stash, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["a point without a grid skips the route", [_truck, [["type", "drop"]], _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["the first leg must start at edge", [_truck + [["from", "00100010"]], _drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["the last leg must end at edge", [_truck, _drop, _truck + [["to", "00100010"]]] call _fnc_fails, true] call RW_test_fnc_check;
["edge in the middle skips the route", [_truck, _drop, _carry + [["to", "edge"]], _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["two legs without a handoff skip the route", [_truck, _carry, _drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["a boat next to a drop skips the route", [_boatIn, _drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["a boat handing over to a leg skips the route", [_boatIn, _carry + [["from", "00950330"]], _drop, _truckOut] call _fnc_fails, true] call RW_test_fnc_check;
["each failure warns once", count (call RW_test_fnc_takeWarnings), 13] call RW_test_fnc_check;

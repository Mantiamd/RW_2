/*
    Builds the RON System settings from the Eden module or the import file's ron section.
    players is carried campaign state: the next import sends the last export's ron result back. Eden has no list for
    it, so a placed module starts with none. A bad save is skipped and the rest are kept. The system still runs
    when none of them are valid, because leaders can still set new RONs this session.
*/
params ["_source"];

private _label = "RON System";

private _spec = [
    ["debug", "Debug", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _raw = [];
if (_source isEqualType createHashMap) then {
    _raw = _source getOrDefault ["players", []];
};
if !(_raw isEqualType []) then {
    [format ["%1 setting 'players' must be a list, so no RON saves were imported.", _label]] call RW_fnc_warn;
    _raw = [];
};

// A getUnitLoadout array: weapons and containers, then headgear and goggles, then binoculars and assigned items.
// Extra trailing values are kept. Missing classes are left for setUnitLoadout, which drops them itself.
private _fnc_loadoutOk = {
    params ["_loadout"];
    if !(_loadout isEqualType []) exitWith { false };
    if (count _loadout < 10) exitWith { false };
    private _ok = true;
    {
        if (_ok && {!((_loadout select _x) isEqualType [])}) then { _ok = false };
    } forEach [0, 1, 2, 3, 4, 5, 8, 9];
    if (_ok && {!((_loadout select 6) isEqualType "")}) then { _ok = false };
    if (_ok && {!((_loadout select 7) isEqualType "")}) then { _ok = false };
    _ok
};

private _sides = ["east", "west", "independent", "civilian"];
private _players = createHashMap;

{
    private _index = _forEachIndex + 1;
    private _entry = _x;
    if (_entry isEqualType []) then {
        _entry = [_entry] call RW_fnc_pairsToHashMap;
    };

    if (isNil "_entry" || {!(_entry isEqualType createHashMap)}) then {
        [format ["%1 save %2 is malformed, so that save was skipped.", _label, _index]] call RW_fnc_warn;
    } else {
        private _uid = _entry getOrDefault ["uid", ""];
        if !(_uid isEqualType "") then { _uid = "" };
        _uid = _uid trim [" ", 0];

        if (_uid isEqualTo "") then {
            [format ["%1 save %2 has no UID, so that save was skipped.", _label, _index]] call RW_fnc_warn;
        } else {
            private _side = _entry getOrDefault ["side", ""];
            private _sideIndex = if (_side isEqualType "") then { _sides findIf { _x == _side } } else { -1 };
            private _sideOk = _sideIndex != -1;
            if (_sideOk) then {
                _side = _sides select _sideIndex;
            } else {
                [format ["%1 save '%2' has no valid side, so that save was skipped.", _label, _uid]] call RW_fnc_warn;
            };

            private _pos = _entry getOrDefault ["pos", []];
            private _posOk = _pos isEqualType [] && {count _pos == 3};
            if (_posOk) then {
                {
                    // || does not skip the second check, and finite only accepts a number.
                    if !(_x isEqualType 0) then {
                        _posOk = false;
                    } else {
                        if (!finite _x) then { _posOk = false };
                    };
                } forEach _pos;
            };
            if (!_posOk) then {
                [format ["%1 save '%2' has no position, so that save was skipped.", _label, _uid]] call RW_fnc_warn;
            };

            private _loadout = _entry getOrDefault ["loadout", []];
            private _loadoutOk = [_loadout] call _fnc_loadoutOk;
            if (!_loadoutOk) then {
                [format ["%1 save '%2' has no loadout, so that save was skipped.", _label, _uid]] call RW_fnc_warn;
            };

            private _dir = _entry getOrDefault ["dir", 0];
            if !(_dir isEqualType 0) then {
                [format ["%1 save '%2' has no direction, so 0 is used.", _label, _uid]] call RW_fnc_warn;
                _dir = 0;
            } else {
                _dir = (_dir % 360 + 360) % 360;
            };

            private _name = _entry getOrDefault ["name", ""];
            if !(_name isEqualType "") then {
                [format ["%1 save '%2' has a name that is not text, so the name is left blank.", _label, _uid]] call RW_fnc_warn;
                _name = "";
            };

            // The group is only a label for the backend. A save is matched to its player by UID.
            private _group = _entry getOrDefault ["group", ""];
            if !(_group isEqualType "") then {
                [format ["%1 save '%2' has a group that is not text, so the group is left blank.", _label, _uid]] call RW_fnc_warn;
                _group = "";
            };

            if (_sideOk && {_posOk} && {_loadoutOk}) then {
                if (_uid in _players) then {
                    [format ["%1 save '%2' is listed twice, so the first one is kept.", _label, _uid]] call RW_fnc_warn;
                } else {
                    _players set [_uid, createHashMapFromArray [
                        ["uid", _uid],
                        ["name", _name],
                        ["side", _side],
                        ["group", _group],
                        ["pos", +_pos],
                        ["dir", _dir],
                        ["loadout", +_loadout]
                    ]];
                };
            };
        };
    };
} forEach _raw;

_settings set ["players", _players];
_settings

/*
    Writes one living player's position, direction and loadout over their saved record. The caller reports.
    ACRE radio IDs are stripped, because a saved ID would collide with the radio issued next session.
    Returns false when there is nothing safe to store, so a disconnect does not mark them for a restore.
*/
params [["_unit", objNull, [objNull]], ["_uid", "", [""]], ["_name", "", [""]]];

if (!isServer) exitWith { false };
if (isNull _unit || {!alive _unit} || {isNil "RW_pp_players"}) exitWith { false };
if (_unit isKindOf "HeadlessClient_F") exitWith { false };

if !(_uid isEqualType "") then { _uid = "" };
if !(_name isEqualType "") then { _name = "" };
if (_uid isEqualTo "") then { _uid = getPlayerUID _unit };
if (_name isEqualTo "") then { _name = name _unit };
if (_uid isEqualTo "") exitWith { false };

private _side = [_unit] call RW_fnc_ppSide;
if (_side isEqualTo "") exitWith { false };

private _loadout = getUnitLoadout _unit;
if (!(_loadout isEqualType []) || {count _loadout < 10}) exitWith { false };
if (!isNil "acre_api_fnc_filterUnitLoadout") then {
    private _filtered = [+_loadout] call acre_api_fnc_filterUnitLoadout;
    if (_filtered isEqualType [] && {count _filtered >= 10}) then { _loadout = _filtered };
};

RW_pp_players set [_uid, createHashMapFromArray [
    ["uid", _uid],
    ["name", _name],
    ["side", _side],
    ["pos", getPosASL _unit],
    ["dir", getDir _unit],
    ["loadout", _loadout]
]];
true

/*
    Takes every intel item and magazine _player carries and records them in a turn-in point's result. _at is the
    turn-in object, or the ID of the Home Base whose zone the player is in. Intel is any class a system's intel drop
    settings can give (RW_fnc_intelDropSettings); what it is worth is left to the backend. Tracked film rolls complete the Photograph objectives photographed on
    them and hand over their recon photos, full cans from a Soil Sample site count toward it, and SR71 blackboxes
    complete an SR71 Blackbox Recovery objective, instead of counting as intel. Server only;
    sent by the actions from RW_fnc_itAction (object) and RW_fnc_hbTurnIn (Home Base).
*/
params [["_at", objNull, [objNull, ""]], ["_player", objNull, [objNull]]];

if (!isServer || {isNull _player}) exitWith {};

private _point = createHashMap;
if (_at isEqualType "") then {
    private _zone = ((missionNamespace getVariable ["RW_hb_turnInZones", []]) select { (_x select 0) isEqualTo _at }) param [0, []];
    // The slack covers movement while the message travels.
    if (_zone isNotEqualTo [] && {(_player distance2D (_zone select 1)) <= (_zone select 2) + 10}) then {
        _point = RW_hb_turnInPoints get _at;
    };
} else {
    _point = _at getVariable ["RW_intelTurnIn_point", createHashMap];
};
if (count _point == 0) exitWith {};

// The items are removed on the player's machine and are gone only a moment later, so a second use before then
// would count them twice.
if (_player getVariable ["RW_intelTurnIn_busy", false]) exitWith {};

private _accepted = missionNamespace getVariable ["RW_intel_classes", createHashMap];
private _items = (items _player) select { (toLower _x) in _accepted };
private _magazines = (magazines _player) select { (toLower _x) in _accepted };

if (_items isEqualTo [] && {_magazines isEqualTo []}) exitWith {
    ["You have no intel to turn in."] remoteExec ["hint", _player];
};

_player setVariable ["RW_intelTurnIn_busy", true];
[{ _this setVariable ["RW_intelTurnIn_busy", false] }, _player, 2] call CBA_fnc_waitAndExecute;

// Read before the removal below, which takes the rolls and cans and their magazine IDs with them.
private _rolls = [_player] call RW_fnc_phTurnIn;
private _photographs = [];
private _reconPhotos = [];
{
    _photographs append (_x select 0);
    _reconPhotos append (_x select 2);
} forEach _rolls;
private _soilSamples = [_player] call RW_fnc_ssTurnIn;
private _blackboxes = [_player] call RW_fnc_srTurnIn;

// removeItem and removeMagazine need the player to be local, which on a dedicated server it never is here.
{ [_player, _x] remoteExec ["removeItem", _player] } forEach _items;
{ [_player, _x] remoteExec ["removeMagazine", _player] } forEach _magazines;

private _counted = _items + _magazines;
{
    private _class = _x select 1;
    private _index = _counted findIf { (toLower _x) == _class };
    if (_index != -1) then { _counted deleteAt _index };
} forEach (_rolls + _soilSamples + _blackboxes);

private _counts = createHashMap;
{
    private _class = toLower _x;
    _counts set [_class, (_counts getOrDefault [_class, 0]) + 1];
} forEach _counted;
_counts = (keys _counts) apply { [_x, _counts get _x] };
private _total = count _counted;

// Same clock and seconds as contacts, so the backend reads every time in the export the same way.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

(_point get "turnIns") pushBack [
    ["player", name _player],
    ["uid", getPlayerUID _player],
    ["group", groupId group _player],
    ["items", _counts],
    ["photographs", _photographs],
    ["reconPhotos", _reconPhotos],
    ["soilSamples", _soilSamples apply { _x select 0 }],
    ["blackboxes", _blackboxes apply { _x select 0 }],
    ["at", [
        ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
        ["seconds", round time]
    ]]
];
_point set ["itemsTotal", (_point get "itemsTotal") + _total];
[_point] call RW_fnc_itReport;

private _parts = [];
if (_rolls isNotEqualTo []) then {
    _parts pushBack format ["%1 roll%2 of film", count _rolls, ["s", ""] select (count _rolls == 1)];
};
if (_soilSamples isNotEqualTo []) then {
    _parts pushBack format ["%1 soil sample%2", count _soilSamples, ["s", ""] select (count _soilSamples == 1)];
};
if (_blackboxes isNotEqualTo []) then {
    _parts pushBack format ["%1 SR-71 blackbox%2", count _blackboxes, ["es", ""] select (count _blackboxes == 1)];
};
if (_total > 0) then {
    _parts pushBack format ["%1 intel item%2", _total, ["s", ""] select (_total == 1)];
};
[format ["Turned in %1.", _parts joinString " and "]] remoteExec ["hint", _player];

if (_point get "debug") then {
    diag_log format ["RW Intel Turn-In '%1': %2 (%3) turned in %4, photographs %5, recon photos %8, soil samples %6, blackboxes %7.", _point get "id", name _player, groupId group _player, _counts, _photographs, _soilSamples apply { _x select 0 }, _blackboxes apply { _x select 0 }, count _reconPhotos];
};

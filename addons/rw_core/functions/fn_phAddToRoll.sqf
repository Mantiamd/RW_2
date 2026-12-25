/*
    Puts a photo taken by _unit on the tracked film roll _roll (see RW_fnc_phRecord): the Photograph objective
    _objective it shows (empty hashmap for none) and the recon photo _photo (see RW_fnc_phRecon; empty for none).
    A subject already on the roll in the same state (alive or dead) is left out, so photographing the same squad
    again adds nothing, but photographing it again once dead adds the dead. Returns true when anything was added.
    Server only.
*/
params [
    ["_roll", createHashMap, [createHashMap]],
    ["_unit", objNull, [objNull]],
    ["_objective", createHashMap, [createHashMap]],
    ["_photo", createHashMap, [createHashMap]]
];

private _added = false;
private _id = _roll get "id";

if (count _objective > 0 && {(_objective get "status") != "photographed"} && {(_objective get "film") in ["", "pending"]}) then {
    _added = true;
    _objective set ["film", _id];
    // A roll that was lost and found again may already hold this site.
    if ((_roll get "objectives") findIf { (_x get "id") isEqualTo (_objective get "id") } == -1) then {
        (_roll get "objectives") pushBack _objective;
    };

    // Same callsign, clock and seconds as completedBy and completedAt, so the backend reads both the same way.
    private _hours = floor dayTime;
    private _minutes = floor ((dayTime - _hours) * 60);
    private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
    _objective set ["photoTaken", true];
    _objective set ["photoTakenBy", groupId group _unit];
    _objective set ["photoTakenAt", [["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]], ["seconds", round time]]];
    _objective set ["progress", [1, 2]];

    [_objective] call RW_fnc_phReport;

    if ((_objective get "settings") get "debug") then {
        diag_log format ["RW Photograph '%1': photographed by %2 (%3), film %4.", _objective get "id", name _unit, groupId group _unit, _id];
    };
};

if (count _photo > 0) then {
    private _seen = _roll get "seen";
    private _new = (_photo get "subjects") select {
        private _key = (_x get "id") + "|" + (_x get "state");
        if (_key in _seen) then { false } else { _seen set [_key, true]; true }
    };
    if (_new isEqualTo []) exitWith {};
    _added = true;

    // The export form: [key, value] pairs, as every other result.
    (_roll get "photos") pushBack [
        ["takenBy", _photo get "takenBy"],
        ["takenAt", _photo get "takenAt"],
        ["grid", _photo get "grid"],
        ["facing", _photo get "facing"],
        ["subjects", _new apply {
            private _subject = _x;
            ["id", "class", "kind", "side", "faction", "state", "moving", "crew", "grid"] apply { [_x, _subject get _x] }
        }]
    ];

    if (missionNamespace getVariable ["RW_photograph_reconDebug", false]) then {
        diag_log format ["RW Photograph recon: %1 new subjects on roll %2, now %3 photos.", count _new, _id, count (_roll get "photos")];
    };
};

_added

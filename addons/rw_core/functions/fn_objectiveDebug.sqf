/*
    Draws an objective's debug markers: its site labelled with type, ID, status and progress and coloured by status,
    plus whichever of these it has: decoy sites, smell radius, sample area, comms radius, blackbox, ejector seat and fire target. A Home Base draws its
    own turn-in and exclusion cylinders.
    Called by RW_fnc_objectiveResult on every report, so the markers follow the status. The objective's Create stores
    "debugDraw" as [site position, settings] only when debug is on. Server only.
*/
params [["_objective", createHashMap, [createHashMap]]];

(_objective get "debugDraw") params ["_pos", "_settings"];

private _status = _objective get "status";
private _color = call {
    if (_status == (_objective getOrDefault ["completeStatus", ""])) exitWith { "ColorGreen" };
    if (_status == "failed") exitWith { "ColorBlack" };
    if (_status == "engaged") exitWith { "ColorRed" };
    if (_status == "spawned") exitWith { "ColorOrange" };
    "ColorYellow"
};
(_objective get "progress") params ["_done", "_required"];
private _label = format ["%1 %2", _objective get "type", _objective get "id"];

private _markers = [["icon", _pos, "mil_objective", _color, format ["%1: %2 %3/%4", _label, _status, _done, _required]]];

private _smell = _settings getOrDefault ["smellHints", false];
if (_smell) then { _markers pushBack ["circle", _pos, _settings get "smellRadius", "ColorBrown"] };

if (_settings getOrDefault ["traps", false]) then {
    _markers pushBack ["circle", _pos, (_settings get "clearRadius") + (_settings get "trapBand"), "ColorKhaki"];
};

// Decoys spawn only for an objective imported as pending.
if ((_settings getOrDefault ["status", "pending"]) == "pending") then {
    {
        private _decoyPos = _x select 0;
        _markers pushBack ["icon", _decoyPos, "mil_objective", "ColorGrey", format ["%1 decoy %2", _label, _forEachIndex + 1]];
        if (_smell) then { _markers pushBack ["circle", _decoyPos, _settings get "smellRadius", "ColorBrown"] };
        if (_settings getOrDefault ["traps", false]) then {
            _markers pushBack ["circle", _decoyPos, (_settings get "clearRadius") + (_settings get "trapBand"), "ColorKhaki"];
        };
    } forEach (_settings getOrDefault ["decoys", []]);
};

// Soil Sample's area where players fill their cans.
if ("radius" in _settings) then { _markers pushBack ["circle", _pos, _settings get "radius", _color] };

// Destroy Comms' reach over Reinforcements zones, measured from the target once it has spawned.
if ("commsRadius" in _objective) then {
    _markers pushBack ["circle", _objective get "commsPos", _objective get "commsRadius", ["ColorGrey", "ColorBlack"] select (_status == "destroyed")];
};

// SR71 Blackbox Recovery's blackbox, until a player picks it up.
if ("boxPos" in _objective) then {
    _markers pushBack ["icon", _objective get "boxPos", "mil_pickup", _color, format ["%1 blackbox", _label]];
};

// Brightlight's ejector seat. The pilot is a live marker drawn by RW_fnc_blPilot.
if ("seatPos" in _objective) then {
    _markers pushBack ["icon", _objective get "seatPos", "mil_pickup", _color, format ["%1 seat", _label]];
};

// POO Site's gun target.
if ("targetPos" in _settings) then {
    private _targetPos = _settings get "targetPos";
    _markers pushBack ["icon", _targetPos, "mil_destroy", "ColorRed", format ["%1 fire target", _label]];
    _markers pushBack ["line", [_pos, _targetPos], "ColorRed"];
};

[_objective get "id", _markers] call RW_fnc_dbDraw;

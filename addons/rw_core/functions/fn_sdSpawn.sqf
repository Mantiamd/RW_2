/*
    Spawns one gun of a Static Defense: its composition, the gun, and a crewman in every turret who never leaves
    it. _gun is the gun's record in the defense's "guns" list, and its "state" follows the gun: "manned", then
    "silenced" once the crew is dead, or "destroyed". Returns the crew group, or grpNull when the gun has no crew
    seats. Server only; called by RW_fnc_spawnScheduler or RW_fnc_sdWatch.
*/
params [["_defense", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_gun", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _defense get "id";
(_gun get "site") params ["_pos", "_dir", "_class", "_entries", "_gunIndex"];

_entries = +_entries;
if (_gunIndex == -1) then { _gunIndex = _entries pushBack [_class, [0, 0, 0], 0, true] };

// The gun keeps its simulation so it can turn, fire and be destroyed.
private _objects = [_entries, _pos, _dir, _settings, _gunIndex] call RW_fnc_objectiveSite;
private _vehicle = _objects select _gunIndex;

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "crewSide"));
private _crewClasses = _settings get "crewClassnames";
if (_crewClasses isEqualTo []) then { _crewClasses = [getText (configFile >> "CfgVehicles" >> typeOf _vehicle >> "crew")] };

private _group = createGroup [_side, true];
{
    private _unit = _group createUnit [selectRandom _crewClasses, _pos, [], 0, "CAN_COLLIDE"];
    _unit moveInTurret [_vehicle, _x];
    _unit disableAI "PATH";
} forEach allTurrets [_vehicle, false];
_group setBehaviour "AWARE";
_group setCombatMode "RED";

private _crew = units _group;
_gun set ["crew", _crew];
_gun set ["state", ["silenced", "manned"] select (_crew isNotEqualTo [])];
_defense set ["spawned", true];

// Killed fires where the object is local; the gun and crew stay on the server, so the counts are kept here.
{
    _x setVariable ["RW_staticDefense", [_defense, _gun]];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        (_unit getVariable "RW_staticDefense") params ["_defense", "_gun"];
        _defense set ["kia", (_defense get "kia") + 1];
        if ((_gun get "state") == "manned" && {((_gun get "crew") findIf { alive _x }) == -1}) then {
            _gun set ["state", "silenced"];
        };
        [_defense, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_defense] call RW_fnc_sdReport;
    }];
} forEach _crew;

_vehicle setVariable ["RW_staticDefense", [_defense, _gun]];
_vehicle addEventHandler ["Killed", {
    params ["_vehicle"];
    (_vehicle getVariable "RW_staticDefense") params ["_defense", "_gun"];
    _gun set ["state", "destroyed"];
    [_defense] call RW_fnc_sdReport;
}];

// The crew is left out of dynamic simulation: a frozen AA gunner would let aircraft pass well inside its range.
if (_crew isNotEqualTo []) then {
    [_crew, _settings, format ["Static Defense '%1'", _id]] call RW_fnc_intelDrop;
    [_defense, [_group], _settings, RW_fnc_sdReport] call RW_fnc_trackContacts;
} else {
    deleteGroup _group;
    _group = grpNull;
    [format ["Static Defense '%1' gun %2 at grid %3 has no crew seats, so it is unmanned.", _id, typeOf _vehicle, _gun get "grid"]] call RW_fnc_warn;
};

[_defense] call RW_fnc_sdReport;

if (_settings get "debug") then {
    diag_log format ["RW Static Defense '%1': spawned %2 at grid %3 with %4 crew and %5 composition objects.",
        _id, typeOf _vehicle, _gun get "grid", count _crew, count _objects - 1];
};

_group

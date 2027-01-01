/*
    Accepts a photo taken by _unit: _target is the Photograph target it shows (objNull for none) and _subjects the
    recon subjects in it (see RW_fnc_phShot). _facing is the camera's compass direction, and _rejected the client's
    counts of candidates left out, logged in debug. Without a target, _miss can hold one that failed only for its
    distance or for foliage, as [target, "far" or "foliage"], and the player is told why.
    The photo goes on the newest tracked film roll the player carries. Without one, the photographer's machine is
    asked for a new roll, and photos taken while that roll is on its way go on it too. Only the first photo of a
    site counts for it, until the film holding it is lost: once no living player carries that roll, the site can be
    photographed again. The old roll still counts if someone finds it and turns it in first. Server only; sent by
    RW_fnc_phShot.
*/
params [
    ["_target", objNull, [objNull]],
    ["_unit", objNull, [objNull]],
    ["_subjects", [], [[]]],
    ["_facing", 0, [0]],
    ["_rejected", [], [[]]],
    ["_miss", [], [[]]]
];

if (!isServer || {isNull _unit} || {!alive _unit}) exitWith {};

private _notes = [];
private _objective = createHashMap;  // empty: no objective in this photo
_miss params [["_missed", objNull, [objNull]], ["_reason", "", [""]]];
private _shown = [_target, _missed] select (isNull _target);
if (!isNull _shown) then {
    private _site = _shown getVariable "RW_photograph_objective";
    if (isNil "_site") exitWith {};
    // The frame and line of sight need the photographer's view, so only the distance is checked again here. The
    // slack covers movement while the message travels.
    if (!isNull _target && {_unit distance _target > ((_site get "settings") get "maxDistance") + 10}) exitWith {};
    private _film = _site get "film";
    if ((_site get "status") != "photographed" && {!(_film in ["", "pending"])}
        && {allPlayers findIf { alive _x && {_film in ([_x] call RW_fnc_phFilmIds)} } == -1}) then {
        _site set ["film", ""];
        if ((_site get "settings") get "debug") then {
            diag_log format ["RW Photograph '%1': nobody carries film %2 any more, so the site can be photographed again.", _site get "id", _film];
        };
    };
    if ((_site get "status") == "photographed" || {(_site get "film") isNotEqualTo ""}) exitWith {
        _notes pushBack "This site has already been photographed.";
    };
    if (isNull _target) exitWith {
        _notes pushBack (["There is too much foliage in front of the objective.", "The objective is too far away. Move closer."] select (_reason == "far"));
    };
    _objective = _site;
};

private _photo = [_unit, _subjects, _facing] call RW_fnc_phRecon;

if (missionNamespace getVariable ["RW_photograph_reconDebug", false] && {_subjects isNotEqualTo [] || {_rejected isNotEqualTo [0, 0, 0]}}) then {
    diag_log format ["RW Photograph recon: %1 (%2) at %3 facing %4: %5 sent, %6 accepted %7, client left out %8 (frame or view, too small, cap).",
        name _unit, groupId group _unit, [getPosATL _unit] call RW_fnc_posToGrid, _facing, count _subjects,
        count (_photo getOrDefault ["subjects", []]),
        (_photo getOrDefault ["subjects", []]) apply { [_x get "class", _x get "state"] }, _rejected];
};

if (count _objective == 0 && {count _photo == 0}) exitWith {
    if (_notes isEqualTo []) then { _notes pushBack "Nothing of note in this photo." };
    [_notes joinString " "] remoteExec ["hint", _unit];
};

if (count _objective > 0) then {
    _notes pushBack "You have a photo of the objective.";
};
if (count _photo > 0) then {
    _notes pushBack format ["The photo shows %1.", _photo get "summary"];
};

// The newest tracked roll the player carries, so later photos fill the same roll.
private _rolls = missionNamespace getVariable ["RW_photograph_rolls", createHashMap];
private _roll = nil;
{
    private _candidate = _rolls get _x;
    if (!isNil "_candidate" && {isNil "_roll" || {(_candidate get "serial") > (_roll get "serial")}}) then {
        _roll = _candidate;
    };
} forEach ([_unit] call RW_fnc_phFilmIds);

if (!isNil "_roll") exitWith {
    private _new = [_roll, _unit, _objective, _photo] call RW_fnc_phAddToRoll;
    if (!_new) then { _notes pushBack "This roll already shows them." };
    [_notes joinString " "] remoteExec ["hint", _unit];
};

// A roll is already on its way to this player: the photo joins it.
private _pending = _unit getVariable "RW_photograph_pending";
if (isNil "_pending") then {
    RW_photograph_pendingSerial = (missionNamespace getVariable ["RW_photograph_pendingSerial", 0]) + 1;
    _pending = createHashMapFromArray [["token", RW_photograph_pendingSerial], ["objectives", []], ["photos", []]];
    _unit setVariable ["RW_photograph_pending", _pending];

    // A photographer who disconnects before the film is added would otherwise block the sites for the rest of the
    // mission.
    [{
        params ["_unit", "_pending"];
        private _current = if (isNull _unit) then { _pending } else { _unit getVariable ["RW_photograph_pending", createHashMap] };
        if ((_current getOrDefault ["token", -1]) == (_pending get "token")) then {
            if (!isNull _unit) then { _unit setVariable ["RW_photograph_pending", nil] };
            { if ((_x get "film") == "pending") then { _x set ["film", ""] } } forEach (_pending get "objectives");
        };
    }, [_unit, _pending], 10] call CBA_fnc_waitAndExecute;

    // A roll started by a site's photo is that site's film class; one started by recon alone is the recon film.
    private _filmClass = if (count _objective == 0) then { RW_photograph_filmClass } else { (_objective get "settings") get "filmClass" };
    _pending set ["filmClass", _filmClass];
    [_filmClass, _unit, (_notes + ["Take the film to an intel turn-in point."]) joinString " "]
        remoteExec ["RW_fnc_phFilm", _unit];
} else {
    [_notes joinString " "] remoteExec ["hint", _unit];
};

if (count _objective > 0) then {
    _objective set ["film", "pending"];
    (_pending get "objectives") pushBack _objective;
};
if (count _photo > 0) then { (_pending get "photos") pushBack _photo };

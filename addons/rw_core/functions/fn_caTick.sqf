/*
    The shared handler of every Civilian Activity village, run every few seconds by CBA. Server only.

    For each village it wakes the residents when the trigger side comes near (RW_fnc_caSpawn), runs each resident
    through his day (RW_fnc_caStep) and takes them away again when the trigger side has left. The two radii differ so a
    player walking along the edge does not make the village come and go. A village also stays while a player can still
    see one of its wanderers, because he may be far from the village by then.
*/
if (!isServer) exitWith {};
if (isNil "RW_ca_villages" || {RW_ca_villages isEqualTo []}) exitWith {};

// Works out sunrise and sunset once for every village. A bad result keeps the previous times, which start as 6 and 18.
private _sunTimes = date call BIS_fnc_sunriseSunsetTime;
if (_sunTimes isEqualType [] && {count _sunTimes == 2} && {(_sunTimes select 0) isEqualType 0} && {(_sunTimes select 1) isEqualType 0}) then {
    RW_ca_sun = _sunTimes;
};
private _sun = missionNamespace getVariable ["RW_ca_sun", [6, 18]];

// Keeps the foot-route queue moving, and gives up on a route that never came back.
[] call RW_fnc_caPaths;

private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x };
private _positions = _players apply { getPosATL _x };

{
    private _village = _x;
    private _settings = _village get "settings";
    private _centre = _village get "centre";
    private _side = _village get "side";
    private _height = _settings get "triggerHeight";

    private _watchers = _players select { (side group _x) isEqualTo _side && {((ASLToAGL getPosASL _x) select 2) <= _height} };
    private _watchPositions = _watchers apply { getPosATL _x };

    // A flying aircraft within airRadius wakes the village too, and one within 200 m more keeps it (RW_fnc_airNear).
    private _air = _settings getOrDefault ["airRadius", 0];

    if (!(_village get "active")) then {
        if (_watchPositions findIf { (_x distance2D _centre) <= (_settings get "activateRadius") } != -1 || {[_centre, _air, _side] call RW_fnc_airNear}) then {
            _village set ["active", true];
            if (_settings get "debug") then { diag_log format ["RW Civilian Activity '%1': village active.", _village get "id"] };
            [_village] call RW_fnc_caReport;
        };
    } else {
        private _keep = _watchPositions findIf { (_x distance2D _centre) <= (_settings get "deactivateRadius") } != -1
            || {_air > 0 && {[_centre, _air + 200, _side] call RW_fnc_airNear}};
        if (!_keep) then {
            // A wanderer far from the village is still kept while a watcher is near him, unless they took him prisoner.
            _keep = ((_village get "residents") findIf {
                private _unit = _x get "unit";
                !isNull _unit && {(_x get "job") == "wanderer"} && {!(_unit getVariable ["ace_captives_isHandcuffed", false])} && {_watchPositions findIf { (_x distance2D _unit) <= (_settings get "deactivateRadius") } != -1}
            }) != -1;
        };
        if (!_keep) then {
            [_village] call RW_fnc_caDespawn;
            _village set ["active", false];
            if (_settings get "debug") then { diag_log format ["RW Civilian Activity '%1': village quiet.", _village get "id"] };
            [_village] call RW_fnc_caReport;
        };
    };

    if (_village get "active") then {
        [_village, _sun, _positions] call RW_fnc_caSpawn;
        // Before the step, so a resident sent home by gunfire can already run.
        [_village] call RW_fnc_caWalk;
        { [_village, _x, _sun] call RW_fnc_caStep } forEach ((_village get "residents") select { !(_x get "dead") && {!isNull (_x get "unit")} });
    };
    // Also when the village has just gone quiet, so the lights go out with the residents.
    [_village] call RW_fnc_caLight;
} forEach RW_ca_villages;

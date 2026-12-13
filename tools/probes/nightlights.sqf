/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: how bright the Civilian Activity house lights look
    (RW_fnc_caLight, dimmed to a faint night light in 1139b05: brightness 0.10-0.15, ambient at half the colour).
    1. Sets the clock to 22:00 and starts the RW_Test catalog village L16_CA_Village through the real handler.
    2. Moves the test player 60 m from the village centre so it wakes, and waits up to 240 s for lit homes.
    3. On the client: counts its lightpoints for the village, then frames up to two lit houses from the street side at
       10 m, 25 m and 50 m (eye height 1.7 m, looking at the light), with no night vision. Files
       rw_nightlight_<house>_<distance>m.png. One extra wide shot of the village from 80 m up: rw_nightlight_overview.png.
    The pictures are the result: the user judges whether a lit house reads as inhabited without lighting the yard.
    Logs "RWT PROBE ..." lines. The runner rewrites the word player to RWT_tp; client code avoids it.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _id = "L16_CA_Village";
private _clientId = owner RWT_tp;
if (!isMultiplayer) then { _clientId = 0 };

private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 22, 0];
sleep 2;
format ["clock 22:00, sunOrMoon %1, moonIntensity %2, overcast %3, fog %4", sunOrMoon, moonIntensity, overcast, fog] call _log;

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "civilianActivity";
[_instruction] call _handler;
private _village = (missionNamespace getVariable ["RW_ca_villages", []]) select { (_x get "id") isEqualTo _id };
if (_village isEqualTo []) exitWith { "FAIL: the village was not created" call _log; "done" call _log };
_village = _village select 0;
private _centre = _village get "centre";
format ["started %1 at %2", _id, [_centre] call RW_fnc_posToGrid] call _log;

RWT_tp setPosATL (_centre getPos [60, 180]);
private _t = time;
waitUntil { sleep 5; (_village getOrDefault ["lit", []]) isNotEqualTo [] || {time - _t > 240} };
private _lit = _village getOrDefault ["lit", []];
format ["active %1, %2 resident(s), %3 lit home(s) after %4 s", _village get "active", count (_village get "residents"), count _lit, round (time - _t)] call _log;
if (_lit isEqualTo []) exitWith { "FAIL: no lit homes" call _log; "done" call _log };
// Let the lights settle on the client.
sleep 10;

RWP_lines = nil;
[[_id, _centre], {
    params ["_id", "_centre"];
    private _lines = [];
    private _lights = (missionNamespace getVariable ["RW_ca_lights", createHashMap]) getOrDefault [_id, []];
    _lights = _lights select { !isNull _x };
    _lines pushBack format ["client: %1 lightpoint(s) for %2", count _lights, _id];
    waitUntil { sleep 0.5; !isNull findDisplay 46 };
    private _fnc_shot = {
        params ["_file", "_eye", "_look"];
        private _cam = "camera" camCreate _eye;
        _cam camSetPos _eye;
        _cam camSetTarget _look;
        _cam cameraEffect ["internal", "back"];
        camUseNVG false;
        _cam camCommit 0;
        sleep 3;
        screenshot _file;
        sleep 1;
        _cam cameraEffect ["terminate", "back"];
        camDestroy _cam;
        _lines pushBack format ["client: %1, eye %2 m from the light", _file, round (_eye distance _look)];
    };
    {
        if (_forEachIndex > 1) exitWith {};
        private _house = _forEachIndex + 1;
        private _lightPos = ASLToAGL (getPosASL _x);
        // From the village centre's side, which is where the street usually is.
        private _dir = _lightPos getDir _centre;
        {
            private _eye = _lightPos getPos [_x, _dir];
            _eye set [2, 1.7];
            [format ["rw_nightlight_%1_%2m.png", _house, _x], _eye, _lightPos] call _fnc_shot;
        } forEach [10, 25, 50];
    } forEach _lights;
    private _over = _centre getPos [60, 200];
    _over set [2, 80];
    ["rw_nightlight_overview.png", _over, _centre] call _fnc_shot;
    [[_lines], { { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0); RWP_lines = true }] remoteExec ["call", 2];
}] remoteExec ["spawn", _clientId];

_t = time;
waitUntil { sleep 1; !isNil "RWP_lines" || {time - _t > 120} };
if (isNil "RWP_lines") then { "FAIL: the client did not finish its shots within 120 s" call _log };
"done" call _log;

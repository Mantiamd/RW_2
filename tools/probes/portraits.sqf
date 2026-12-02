/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: a file-photo portrait of every plain character face, for the
    Recondo Wars Backend Manager (request: RWBM docs\RW2_PORTRAITS_REQUEST.md).
    Faces: every rtbf_cc_* class in CfgFaces that does not end in _camo (65 at the time of writing).
    The server sets midday with light cloud (soft light, no hard shadows) and no fog or rain, then sends the studio to
    the test player's machine, which builds it locally and takes the shots:
    - one unarmed man (an agent, AI off), bareheaded, no facewear or NVGs, the same plain collared shirt on every face,
      standing in the unarmed idle pose, facing south. At noon the sun is in the south, so it is behind the camera
      and his shadow falls on the ground, not the wall.
    - a plain light wall 3 m behind him; terrain objects within 40 m hidden and grass off, on this machine only.
    - the same camera for every face: 1.5 m in front at eye height, FOV 0.2, no depth of field, HUD hidden.
    - for each face: setFace, a neutral expression, a wait for the textures, then rw_portrait_<face>.png and a second
      shot rw_portrait_<face>_alt.png 1.5 s later in case the first caught a blink.
    Logs "RWT PROBE portrait <face> <file>" per face (or "... failed <reason>"), the shirt, wall and image size used,
    and finally "portraits: <n> of <total> taken". About 6 minutes plus start-up.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
player setCaptive true;
player allowDamage false;

private _faces = [];
{
    private _c = configName _x;
    if ((toLower _c) find "rtbf_cc_" == 0 && {(toLower _c) select [count _c - 5] isNotEqualTo "_camo"}) then { _faces pushBack _c };
} forEach ("true" configClasses (configFile >> "CfgFaces" >> "Man_A3"));
format ["plain rtbf_cc_* faces: %1 (65 expected)", count _faces] call _log;
if (_faces isEqualTo []) exitWith { "no plain rtbf_cc_* faces in CfgFaces: stopping" call _log; "portraits: 0 of 0 taken" call _log };

// Light: noon, light cloud for soft light, no rain or fog. Set on the server, so every machine has it.
private _date = date;
_date set [3, 12];
_date set [4, 0];
setDate _date;
0 setOvercast 0.45;
0 setRain 0;
0 setFog 0;
0 setLightnings 0;
forceWeatherChange;
sleep 3;
format ["date %1, overcast %2, fog %3, rain %4", date, overcast, fog, rain] call _log;

// Runs on the test player's machine.
private _studio = {
    params ["_faces", "_me"];
    private _send = { [_this, { diag_log text ("RWT PROBE " + _this) }] remoteExec ["call", 2] };

    // A dry spot 30 m from the player, the man facing south; the player stays behind the camera.
    private _start = getPosATL _me;
    private _spot = [];
    {
        private _p = _start getPos [30, _x];
        if (!surfaceIsWater _p && {!surfaceIsWater (_p getPos [4, 0])} && {!surfaceIsWater (_p getPos [3, 180])}) exitWith { _spot = _p };
    } forEach [0, 90, 270, 45, 315, 135, 225, 180];
    if (_spot isEqualTo []) then { _spot = _start getPos [6, 0] };
    _spot set [2, 0];
    _me setPosATL (_spot getPos [25, 180]);
    _me setDir 0;

    { hideObject _x } forEach (nearestTerrainObjects [_spot, [], 40, false]);
    setTerrainGrid 50;

    // The wall: a flat light-grey panel 3 m north of the man, built of two panels back to back so either face shows.
    private _tex = "#(argb,8,8,3)color(0.82,0.81,0.78,1)";
    private _wallPos = _spot getPos [3, 0];
    private _wallInfo = "";
    if (isClass (configFile >> "CfgVehicles" >> "UserTexture10m_F")) then {
        {
            private _w = createVehicleLocal ["UserTexture10m_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
            _w setDir _x;
            _w setPosATL (_wallPos vectorAdd [0, 0, -2]);
            _w setObjectTexture [0, _tex];
        } forEach [0, 180];
        _wallInfo = "UserTexture10m_F x2";
    } else {
        // 1 m panels, 5 wide and 4 high from 0.5 m up.
        for "_i" from -2 to 2 do {
            for "_j" from 0 to 3 do {
                {
                    private _w = createVehicleLocal ["UserTexture1m_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
                    _w setDir _x;
                    _w setPosATL ((_wallPos getPos [_i, 90]) vectorAdd [0, 0, 0.5 + _j]);
                    _w setObjectTexture [0, _tex];
                } forEach [0, 180];
            };
        };
        _wallInfo = "UserTexture1m_F 5 x 4 x2";
    };

    // The man.
    private _shirts = ["U_C_Man_casual_1_F", "U_C_Poloshirt_burgundy", "U_C_Poloshirt_blue", "U_C_Poor_1"];
    private _shirt = _shirts select { isClass (configFile >> "CfgWeapons" >> _x) } param [0, ""];
    private _man = createAgent ["C_man_1", _spot, [], 0, "CAN_COLLIDE"];
    _man setPosATL _spot;
    _man setDir 180;
    _man disableAI "ALL";
    _man allowDamage false;
    removeAllWeapons _man;
    removeAllItems _man;
    removeAllAssignedItems _man;
    removeVest _man;
    removeBackpack _man;
    removeHeadgear _man;
    removeGoggles _man;
    if (_shirt isNotEqualTo "") then { _man forceAddUniform _shirt };
    _man switchMove "AmovPercMstpSnonWnonDnon";
    _man setMimic "neutral";
    format ["studio at %1 (%2 m from the start), wall %3, shirt %4 '%5', unit %6", [_spot] call RW_fnc_posToGrid, round (_start distance2D _spot),
        _wallInfo, uniform _man, getText (configFile >> "CfgWeapons" >> uniform _man >> "displayName"), typeOf _man] call _send;
    sleep 4;

    // The camera: 1.5 m in front of the head, level with it, FOV 0.2, no depth of field, no HUD.
    private _head = _man modelToWorldVisual (_man selectionPosition "head");
    private _eye = (_head getPos [1.5, 180]);
    _eye set [2, _head select 2];
    private _cam = "camera" camCreate _eye;
    _cam cameraEffect ["internal", "back"];
    _cam camSetPos _eye;
    _cam camSetTarget _head;
    _cam camSetFov 0.2;
    _cam camSetFocus [-1, -1];
    _cam camCommit 0;
    showCinemaBorder false;
    showHUD false;
    showChat false;
    format ["camera at %1 m height, head at %2 m, distance %3 m, FOV 0.2; image size %4 x %5", (_eye select 2) toFixed 2,
        (_head select 2) toFixed 2, (_eye distance _head) toFixed 2, getResolution select 0, getResolution select 1] call _send;
    sleep 3;

    private _taken = 0;
    {
        private _face = _x;
        _man setFace _face;
        _man setMimic "neutral";
        _man setDir 180;
        sleep ([2.5, 6] select (_forEachIndex == 0));
        if ((toLower face _man) isNotEqualTo (toLower _face)) then {
            format ["portrait %1 failed: the man has face '%2'", _face, face _man] call _send;
        } else {
            private _file = format ["rw_portrait_%1.png", _face];
            screenshot _file;
            sleep 1.5;
            screenshot format ["rw_portrait_%1_alt.png", _face];
            sleep 0.7;
            _taken = _taken + 1;
            format ["portrait %1 %2", _face, _file] call _send;
        };
    } forEach _faces;

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    showHUD true;
    showChat true;
    deleteVehicle _man;
    [[_taken, count _faces], {
        params ["_n", "_total"];
        diag_log text format ["RWT PROBE portraits: %1 of %2 taken", _n, _total];
        missionNamespace setVariable ["RWP_portraitsDone", true];
    }] remoteExec ["call", 2];
};

missionNamespace setVariable ["RWP_portraitsDone", false];
[[_faces, player], _studio] remoteExec ["spawn", player];
private _t = time;
private _limit = 120 + 6 * count _faces;
waitUntil { sleep 2; (missionNamespace getVariable ["RWP_portraitsDone", false]) || {time - _t > _limit} };
if !(missionNamespace getVariable ["RWP_portraitsDone", false]) then {
    format ["no answer from the client after %1 s", _limit] call _log;
    format ["portraits: unknown of %1 taken (the client did not finish)", count _faces] call _log;
};
"done" call _log;

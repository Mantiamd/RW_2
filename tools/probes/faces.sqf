/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: TheDUDE's character faces (the rtbf_campaign_* addons).
    1. Server: logs which of the six rtbf_campaign_* CfgPatches are loaded, how many rtbf_cc_* faces CfgFaces holds
       (90 expected), and any face whose displayName does not resolve from its stringtable, or whose texture or
       material is empty.
    2. Sets midday, clear weather, and stands one bareheaded civilian per face in rows on the nearest open dry ground, facing south.
       Each gets its face the way HVTs and POWs do: RW_fnc_objectiveIdentity sent to every machine with the unit as
       the JIP key.
    3. Logs on the server how many units carry their face, then asks the client the same, because setFace only
       acts on the machine that runs it and the client is what players see.
    4. The client takes one close-up of every face (rw_faces_<nn>_<class>.png), then two wide shots of the rows
       (rw_faces_rows_*.png).
    5. Damages the head of the first plain and first camo face, so the wounded materials show (rw_faces_wounded_*).
    6. Gives the test player a face the way Player Options does (setFace to every machine, the player as JIP key),
       checks it on the server and the client, and takes a shot of the player's face (rw_faces_player.png).
    Logs "RWT PROBE ..." lines and a final "faces: <n> of <n> on the server, <n> on the client, <n> shots" line.
    Runs scheduled on the server; the mission ends when it returns. About 8 minutes plus start-up.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
player setCaptive true;
player allowDamage false;

// 1. Config.
private _addons = ["rtbf_campaign_us_advisors", "rtbf_campaign_ldnn", "rtbf_campaign_pru", "rtbf_campaign_vn_young", "rtbf_campaign_vn_middle", "rtbf_campaign_vn_older"];
private _missing = _addons select { !isClass (configFile >> "CfgPatches" >> _x) };
format ["addons loaded: %1 of %2%3", count _addons - count _missing, count _addons, ["", "; missing " + str _missing] select (_missing isNotEqualTo [])] call _log;

private _faces = [];
private _badCfg = [];
{
    private _c = configName _x;
    if ((toLower _c) find "rtbf_cc_" == 0) then {
        _faces pushBack _c;
        private _dn = getText (_x >> "displayName");
        if (_dn isEqualTo "" || {(_dn find "$STR") == 0} || {(toUpper _dn) find "STR_RTBF" >= 0}) then { _badCfg pushBack (_c + " displayName '" + _dn + "'") };
        if (getText (_x >> "texture") isEqualTo "" || {getText (_x >> "material") isEqualTo ""}) then { _badCfg pushBack (_c + " has no texture or material") };
    };
} forEach ("true" configClasses (configFile >> "CfgFaces" >> "Man_A3"));
format ["CfgFaces rtbf_cc_* faces: %1 (90 expected); config problems: %2", count _faces, count _badCfg] call _log;
{ ("config problem: " + _x) call _log } forEach _badCfg;
private _sample = (_faces select [0, 3]) apply { _x + " = '" + getText (configFile >> "CfgFaces" >> "Man_A3" >> _x >> "displayName") + "'" };
format ["sample display names: %1", _sample] call _log;
if (_faces isEqualTo []) exitWith { "no rtbf_cc_* faces in CfgFaces: stopping" call _log };

// 2. Light, weather and the line-up.
private _date = date;
_date set [3, 12];
_date set [4, 0];
setDate _date;
0 setOvercast 0;
0 setRain 0;
0 setFog 0;
forceWeatherChange;

// Open dry ground for the line-up: a 25 x 40 m block with no water at its corners and few trees, bushes or buildings.
private _start = getPosATL player;
private _hub = [];
{
    private _d = _x;
    {
        private _c = _start getPos [_d, _x];
        private _corners = [[-13, -12], [13, -12], [-13, 40], [13, 40], [0, 14]] apply { _c vectorAdd [_x select 0, _x select 1, 0] };
        if ((_corners findIf { surfaceIsWater _x }) < 0
            && {count (nearestTerrainObjects [_c vectorAdd [0, 14, 0], ["TREE", "SMALL TREE", "BUSH", "HOUSE", "BUILDING", "WALL", "FENCE", "ROCK"], 28, false]) < 4}
            && {count ((_c vectorAdd [0, 14, 0]) nearObjects ["Building", 28]) == 0}) exitWith { _hub = _c };
    } forEach [0, 45, 90, 135, 180, 225, 270, 315];
    if (_hub isNotEqualTo []) exitWith {};
} forEach [0, 60, 120, 200, 300, 450, 650, 900];
if (_hub isEqualTo []) then { _hub = _start; "no open dry block within 900 m: lining up at the start anyway" call _log };
_hub set [2, 0];
format ["line-up block at %1, %2 m from the start", [_hub] call RW_fnc_posToGrid, round (_start distance2D _hub)] call _log;
private _cls = ["C_man_1", "C_man_polo_1_F", "B_Soldier_F"] select { isClass (configFile >> "CfgVehicles" >> _x) } param [0, ""];
format ["line-up unit class: %1", _cls] call _log;
if (_cls isEqualTo "") exitWith { "no plain man class found: stopping" call _log };

private _group = createGroup [civilian, true];
private _units = [];
private _perRow = 10;
{
    private _row = floor (_forEachIndex / _perRow);
    private _col = _forEachIndex mod _perRow;
    private _pos = _hub vectorAdd [(_col - (_perRow - 1) / 2) * 2.5, _row * 4, 0];
    _pos set [2, 0];
    private _u = _group createUnit [_cls, _pos, [], 0, "CAN_COLLIDE"];
    _u setPosATL _pos;
    _u setDir 180;
    _u allowDamage false;
    _u setCaptive true;
    _u disableAI "ALL";
    _u enableAI "ANIM";
    removeHeadgear _u;
    removeGoggles _u;
    _u setVariable ["RWP_face", _x, true];
    [_u, "", _x, ""] remoteExec ["RW_fnc_objectiveIdentity", 0, _u];
    _units pushBack _u;
} forEach _faces;
missionNamespace setVariable ["RWP_faceUnits", _units, true];
format ["%1 units stood in %2 rows of up to %3, facing south", count _units, ceil (count _units / _perRow), _perRow] call _log;
sleep 5;

// 3. The server's view.
private _wrong = _units select { (toLower face _x) isNotEqualTo (toLower (_x getVariable ["RWP_face", ""])) };
private _serverOk = count _units - count _wrong;
format ["server: %1 of %2 units carry their face", _serverOk, count _units] call _log;
{ format ["server: %1 has '%2', wanted %3", _x, face _x, _x getVariable "RWP_face"] call _log } forEach (_wrong select [0, 10]);

// Runs on the test player's machine: checks the faces, takes the shots, sends the lines back.
private _clientLook = {
    params ["_label", "_mode", "_units"];
    private _lines = [];
    private _shots = 0;
    private _wrong = _units select { (toLower face _x) isNotEqualTo (toLower (_x getVariable ["RWP_face", ""])) };
    _lines pushBack format ["%1 client: %2 of %3 units carry their face", _label, count _units - count _wrong, count _units];
    { _lines pushBack format ["%1 client: %2 has '%3', wanted %4", _label, _x, face _x, _x getVariable ["RWP_face", "?"]] } forEach (_wrong select [0, 10]);

    private _cam = "camera" camCreate [0, 0, 0];
    _cam cameraEffect ["internal", "back"];
    showCinemaBorder false;
    private _fnc_shot = {
        params ["_file", "_eye", "_look"];
        _cam camSetPos _eye;
        _cam camSetTarget _look;
        _cam camCommit 0;
        sleep 1.5;
        screenshot _file;
        sleep 0.7;
        _shots = _shots + 1;
    };
    private _fnc_head = { params ["_u"]; _u modelToWorldVisual (_u selectionPosition "head") };

    if (_mode isEqualTo "faces") then {
        {
            private _head = [_x] call _fnc_head;
            // A little to the side, so the face reads in three-quarter view.
            private _eye = _head vectorAdd ((vectorDir _x) vectorMultiply 0.75) vectorAdd ((vectorDir _x) vectorCrossProduct [0, 0, 1] vectorMultiply 0.25) vectorAdd [0, 0, 0.03];
            private _n = str (_forEachIndex + 1);
            if (count _n < 2) then { _n = "0" + _n };
            [format ["rw_faces_%1_%2.png", _n, _x getVariable ["RWP_face", "x"]], _eye, _head] call _fnc_shot;
        } forEach _units;
        // The front row is the first ten units; the block runs north from there.
        private _front = getPosATL (_units select (5 min (count _units - 1)));
        ["rw_faces_rows_front.png", _front vectorAdd [-1.25, -13, 4], _front vectorAdd [-1.25, 8, 1]] call _fnc_shot;
        private _first = getPosATL (_units select 0);
        ["rw_faces_rows_close.png", _first vectorAdd [2, -5, 1.7], _first vectorAdd [5, 0, 1.5]] call _fnc_shot;
    };
    if (_mode isEqualTo "wounded") then {
        { [format ["rw_faces_wounded_%1.png", _x getVariable ["RWP_face", "x"]], ([_x] call _fnc_head) vectorAdd ((vectorDir _x) vectorMultiply 0.75), [_x] call _fnc_head] call _fnc_shot } forEach _units;
    };
    if (_mode isEqualTo "player") then {
        private _p = _units select 0;
        _lines pushBack format ["%1 client: player face '%2'", _label, face _p];
        ["rw_faces_player.png", ([_p] call _fnc_head) vectorAdd ((vectorDir _p) vectorMultiply 0.8), [_p] call _fnc_head] call _fnc_shot;
    };
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    _lines pushBack format ["%1 client: %2 screenshots requested", _label, _shots];
    [[_lines, _shots, count _units - count _wrong], {
        params ["_lines", "_shots", "_ok"];
        { diag_log text ("RWT PROBE " + _x) } forEach _lines;
        missionNamespace setVariable ["RWP_shots", (missionNamespace getVariable ["RWP_shots", 0]) + _shots];
        missionNamespace setVariable ["RWP_clientOk", _ok];
        missionNamespace setVariable ["RWP_lookDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_look = {
    params ["_label", "_mode", "_units", "_wait"];
    missionNamespace setVariable ["RWP_lookDone", false];
    [[_label, _mode, _units], _clientLook] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 1; (missionNamespace getVariable ["RWP_lookDone", false]) || {time - _t > _wait} };
    if !(missionNamespace getVariable ["RWP_lookDone", false]) then { format ["%1: no answer from the client after %2 s", _label, _wait] call _log };
};

// 3 and 4. The client's view and the shots. Keep the player near so the units stay at full detail.
player setPosATL (_hub vectorAdd [0, -10, 0]);
sleep 3;
["line-up", "faces", _units, 600] call _fnc_look;
private _clientOk = missionNamespace getVariable ["RWP_clientOk", -1];

// 5. Wounded materials: the first plain and the first camo face.
private _hurt = [_units findIf { (_x getVariable "RWP_face") find "_camo" < 0 }, _units findIf { (_x getVariable "RWP_face") find "_camo" >= 0 }] select { _x >= 0 } apply { _units select _x };
{ _x allowDamage true; _x setHitPointDamage ["HitHead", 0.6]; _x setHitPointDamage ["HitFace", 0.6]; _x allowDamage false } forEach _hurt;
format ["wounded: %1, head damage %2", _hurt apply { _x getVariable "RWP_face" }, _hurt apply { _x getHitPointDamage "HitHead" }] call _log;
sleep 2;
["wounded", "wounded", _hurt, 60] call _fnc_look;

// 6. The player, the way Player Options forces a face.
private _playerFace = _faces select ((_faces findIf { (_x find "rtbf_cc_us_") == 0 && {(_x find "_camo") >= 0} }) max 0);
player setVariable ["RWP_face", _playerFace, true];
[player, _playerFace] remoteExec ["setFace", 0, player];
sleep 4;
format ["player: wanted %1, server sees '%2'", _playerFace, face player] call _log;
["player", "player", [player], 60] call _fnc_look;

format ["faces: %1 of %2 on the server, %3 on the client, %4 shots", _serverOk, count _units, _clientOk, missionNamespace getVariable ["RWP_shots", 0]] call _log;
{ deleteVehicle _x } forEach _units;
"done" call _log;

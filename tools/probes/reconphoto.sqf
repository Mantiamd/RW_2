/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: recon photos (RW_fnc_phReconEnable, RW_fnc_phShot,
    RW_fnc_phPhoto, RW_fnc_phRecon, RW_fnc_phFilm, RW_fnc_phRecord, RW_fnc_phAddToRoll, RW_fnc_phTurnIn,
    RW_fnc_itTurnIn).

    The SOG picture event needs a real photo, so the probe calls RW_fnc_phShot on the client the way the event
    handler does. The player is moved to the test place and faces north, looking level, in first person. The client
    ignores mouse and keyboard during the probe (in probe_reconphoto_ded7 the view was turned away), and the view is
    checked before every photo.

    The test place is a dry spot with the ground in clear view out to 60 m north; the terrain objects within 70 m of
    the subjects are hidden for the probe and shown again at the end.
    1. Setup: an Intel Turn-In created by the probe turns recon on: server range and film class, film class accepted
       as intel, client RW_photograph_recon.
    2. Subjects ahead of the player (north): 3 living east men at 40 m, an east truck with crew at 45 m, a dead east
       man at 35 m. Left out: a west man and a civilian in frame, an east man behind the player, an east man 480 m
       away (too small).
    3. Photo 1: one new film roll on the client, tracked on the server, one photo with exactly the expected subjects,
       with the right kind, state, side and crew.
    4. Photo 2, same view: no new roll, no new photo (all already on the roll).
    5. One living man killed, photo 3: one new photo holding only him, dead.
    6. Turn-in: the result's turn-in has 2 recon photos and no photographs; the roll is no longer tracked and the
       film is gone from the client.
    7. Two photos at once with no roll: one roll only (the second photo joins the roll on its way).
    8. Photograph objective 60 m ahead with no defenders, turned in with the recon roll's film: objective
       photographed, its ID in photographs.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check and a summary at the end.
    The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3 (%4)", isMultiplayer, isDedicated, name player, typeOf player] call _log;
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
private _fails = 0;
private _checks = 0;
private _film = "rw_inv_film_roll";

private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};

// What the client's camera has of the man with net ID _this, by the rule RW_fnc_phShot uses for men: [seen, per point
// (eye, body, ground) [in frame, visibility, screen position], eye height, view pitch, animation].
private _viewCode =
    "private _man = objectFromNetId _this; "
    + "private _eye = eyePos player; "
    + "private _points = [eyePos _man, aimPos _man, (getPosASL _man) vectorAdd [0, 0, 0.3]] apply { "
        + "private _s = worldToScreen ASLToAGL _x; "
        + "private _in = _s isNotEqualTo [] && {(_s select 0) >= safeZoneX} && {(_s select 0) <= safeZoneX + safeZoneW} && {(_s select 1) >= safeZoneY} && {(_s select 1) <= safeZoneY + safeZoneH}; "
        + "[_in, (round (100 * ([player, 'VIEW', _man] checkVisibility [_eye, _x]))) / 100, _s apply { (round (_x * 100)) / 100 }] "
    + "}; "
    + "[(_points findIf { (_x select 0) && {(_x select 1) >= 0.4} }) != -1, _points, "
    + "(round (100 * ((_eye select 2) - ((getPosASL player) select 2)))) / 100, round asin ((getCameraViewDirection player) select 2), animationState player] ";
// Runs code (a string) on the client with _this = _args and returns its result, or nil after 20 s.
private _fnc_ask = {
    params ["_code", ["_args", []]];
    missionNamespace setVariable ["RWP_answer", nil];
    [[_code, _args], {
        params ["_code", "_args"];
        private _r = _args call compile _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 20} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 20 s" call _log; nil };
    RWP_answer
};

private _fnc_filmCount = {
    private _n = [format ["{ _x == '%1' } count magazines player", _film]] call _fnc_ask;
    if (isNil "_n") then { -1 } else { _n }
};
// The client's view: [bearing, pitch], both 0 when it looks level and north.
private _fnc_level = {
    private _level = ["private _v = getCameraViewDirection player; [round ((_v select 0) atan2 (_v select 1)), round asin (_v select 2)] "] call _fnc_ask;
    if (isNil "_level") then { _level = [180, 90] };
    ["control: " + _this, abs (_level select 0) <= 3 && {abs (_level select 1) <= 5}, str _level] call _fnc_check;
};
private _fnc_shoot = {
    params ["_label"];
    ["player setDir 0; player switchCamera 'INTERNAL'; sleep 0.5; true"] call _fnc_ask;
    (format ["%1: the client looks level and north", _label]) call _fnc_level;
    ["[player] call RW_fnc_phShot; true"] call _fnc_ask;
    sleep 3;
    format ["%1 taken", _label] call _log;
};
private _fnc_rolls = { values (missionNamespace getVariable ["RW_photograph_rolls", createHashMap]) };
private _fnc_pair = { params ["_pairs", "_key"]; private _i = _pairs findIf { (_x select 0) == _key }; if (_i == -1) then { nil } else { (_pairs select _i) select 1 } };

// A dry place with the ground in clear view from the player out to 60 m north. Tien Giang has no ground bare of
// trees and bushes for 80 m, so the terrain objects around it are hidden for the probe and shown again at the end.
private _types = ["TREE", "SMALL TREE", "BUSH", "HOUSE", "BUILDING", "WALL", "FENCE", "ROCK", "ROCKS", "HIDE", "STONE"];
private _fnc_clearView = {
    params ["_p"];
    private _eye = (AGLToASL _p) vectorAdd [0, 0, 1.6];
    ([[-12, 35], [0, 40], [16, 45], [0, 60], [10, 30], [-16, 30]] findIf {
        terrainIntersectASL [_eye, (AGLToASL (_p vectorAdd [_x select 0, _x select 1, 0])) vectorAdd [0, 0, 1]]
    }) == -1
};
// Bodies lie low, so a dip, a bank or ground cover that leaves a standing man in view can hide one
// (probe_reconphoto_ded4 and ded6). Lowest visibility, from the client's own eye, of the spots of the two bodies and a
// little way round them, just above the ground. _this is the test place.
private _lowCode =
    "private _eye = eyePos player; "
    + "private _pos = _this; "
    + "selectMin ([[-12, 35], [-13, 34], [-11, 36], [-12, 37], [0, 40], [-1, 39], [1, 41], [0, 42]] apply { "
        + "[player, 'VIEW'] checkVisibility [_eye, (AGLToASL (_pos vectorAdd [_x select 0, _x select 1, 0])) vectorAdd [0, 0, 0.2]] "
    + "}) ";
["disableUserInput true; true"] call _fnc_ask;
private _places = [];
{
    private _p = _x select 0;
    _p set [2, 0];
    if (surfaceIsWater _p || {surfaceIsWater (_p vectorAdd [0, 60, 0])} || {!([_p] call _fnc_clearView)}) then { continue };
    if ((_p nearEntities [["CAManBase", "LandVehicle"], 100]) isNotEqualTo []) then { continue };
    // Fewest buildings and walls to hide, then fewest terrain objects of any kind.
    private _score = 1000 * count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], ["HOUSE", "BUILDING", "WALL", "FENCE"], 70])
        + count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], _types, 70]);
    _places pushBack [_score, count _places, _p];
} forEach (selectBestPlaces [getPosATL player, 3000, "meadow - houses - sea", 30, 60]);
if (_places isEqualTo []) exitWith { "FAIL: no dry place with a clear view north found near the player" call _log; "done" call _log };
_places sort true;
_places resize (20 min count _places);

// The player looks at each place in turn until one shows the ground where the bodies will lie; otherwise the best one.
private _pos = [];
private _best = -1;
private _hidden = [];
private _fnc_hide = {
    _hidden = (nearestTerrainObjects [_this vectorAdd [0, 30, 0], _types, 70]) select { !isObjectHidden _x };
    { _x hideObjectGlobal true } forEach _hidden;
};
private _fnc_show = { { _x hideObjectGlobal false } forEach _hidden; _hidden = [] };
{
    private _p = _x select 2;
    _p call _fnc_hide;
    [format ["player setPosATL %1; player setDir 0; player switchCamera 'INTERNAL'; sleep 2; true", _p]] call _fnc_ask;
    private _low = [_lowCode, _p] call _fnc_ask;
    if (isNil "_low") then { _low = -1 };
    format ["place %1 at %2: ground visibility %3", _forEachIndex + 1, _p, _low] call _log;
    call _fnc_show;
    if (_low > _best) then { _best = _low; _pos = _p };
    if (_best >= 0.6) exitWith {};
} forEach _places;
if (_pos isEqualTo []) exitWith { "FAIL: no answer about any place from the client" call _log; "done" call _log };
_pos call _fnc_hide;
format ["hid %1 terrain objects around the test place", count _hidden] call _log;
["control: the ground where the bodies lie is in view", _best >= 0.5, str _best] call _fnc_check;
format ["open ground at %1 (grid %2)", _pos, [_pos] call RW_fnc_posToGrid] call _log;
[format ["player setPosATL %1; player setDir 0; player switchCamera 'INTERNAL'; true", _pos]] call _fnc_ask;
sleep 3;

// 1. Setup.
["probe_recon_it", _pos getPos [12, 180], createHashMapFromArray [["debug", true], ["objectClass", "Land_CampingTable_F"], ["direction", 0], ["objects", []]]] call RW_fnc_itCreate;
sleep 3;
private _table = (nearestObjects [_pos getPos [12, 180], ["Land_CampingTable_F"], 5]) param [0, objNull];
["turn-in object spawned", !isNull _table] call _fnc_check;
["server recon range set", !isNil "RW_photograph_reconRange", str (missionNamespace getVariable ["RW_photograph_reconRange", -1])] call _fnc_check;
["film class accepted as intel", _film in (missionNamespace getVariable ["RW_intel_classes", createHashMap])] call _fnc_check;
private _c = ["if (isNil 'RW_photograph_recon') then { [] } else { [RW_photograph_recon get 'range', RW_photograph_recon get 'minSize', !isNil 'RW_photograph_classes'] }"] call _fnc_ask;
["client got recon settings and the camera hook", !isNil "_c" && {count _c == 3} && {_c select 2}, str _c] call _fnc_check;
["player switchCamera 'INTERNAL'; player removeMagazines 'rw_inv_film_roll'; true"] call _fnc_ask;

// 2. Subjects.
private _fnc_man = {
    params ["_side", "_class", "_offset"];
    private _grp = createGroup [_side, true];
    private _u = _grp createUnit [_class, _pos vectorAdd _offset, [], 0, "CAN_COLLIDE"];
    _u setPosATL (_pos vectorAdd _offset);
    // Unarmed and inert, so nobody fights or moves between photos and the alive and dead states hold.
    removeAllWeapons _u;
    { _u disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"];
    _u setDir 180;
    _u setUnitPos "UP";
    _u
};
private _men = [[-6, 40, 0], [0, 40, 0], [6, 40, 0]] apply { [east, "O_hssn_pavn65_rifleman_sks", _x] call _fnc_man };
private _dead = [east, "O_hssn_pavn65_rifleman_sks", [-12, 35, 0]] call _fnc_man;
private _truck = createVehicle ["O_Truck_02_transport_F", _pos vectorAdd [16, 45, 0], [], 0, "CAN_COLLIDE"];
_truck setDir 270;
_truck setFuel 0;
createVehicleCrew _truck;
_truck lock 2;
{ private _c = _x; removeAllWeapons _c; { _c disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"] } forEach crew _truck;
{ _x allowCrewInImmobile true } forEach [_truck];
private _west = [west, "B_Soldier_F", [10, 30, 0]] call _fnc_man;
private _civ = [civilian, "C_man_1", [-16, 30, 0]] call _fnc_man;
private _behind = [east, "O_hssn_pavn65_rifleman_sks", [0, -40, 0]] call _fnc_man;
private _far = [east, "O_hssn_pavn65_rifleman_sks", [0, 480, 0]] call _fnc_man;
sleep 2;
_dead setDamage 1;
sleep 5;
format ["truck crew %1 (%2), side %3", count crew _truck, side _truck, crew _truck apply { typeOf _x }] call _log;

private _expected = (_men + [_dead, _truck]) apply { netId _x };
private _excluded = [_west, _civ, _behind, _far] apply { netId _x };

// 3. Photo 1. What the camera has of each man first, so a man left out of the photo can be told from a hidden one.
["player setDir 0; player switchCamera 'INTERNAL'; sleep 1; true"] call _fnc_ask;
{
    private _view = [_viewCode, netId _x] call _fnc_ask;
    if (isNil "_view") then { _view = ["no answer"] };
    [format ["control: %1 %2 (%3) is in frame and in view", typeOf _x, netId _x, ["dead", "alive"] select alive _x], (_view select 0) isEqualTo true, str _view] call _fnc_check;
} forEach (_men + [_dead]);
private _before = call _fnc_filmCount;
["photo 1"] call _fnc_shoot;
private _after = call _fnc_filmCount;
["photo 1: one new film roll on the client", _after == _before + 1, format ["%1 -> %2", _before, _after]] call _fnc_check;
private _rolls = call _fnc_rolls;
["photo 1: one roll tracked", count _rolls == 1, str count _rolls] call _fnc_check;
if (count _rolls != 1) exitWith { { _x hideObjectGlobal false } forEach _hidden; format ["summary: %1 of %2 checks failed", _fails, _checks] call _log; "done" call _log };
private _roll = _rolls select 0;
private _photos = _roll get "photos";
["photo 1: one photo on the roll", count _photos == 1, str count _photos] call _fnc_check;
private _subjects = [_photos select 0, "subjects"] call _fnc_pair;
if (isNil "_subjects") then { _subjects = [] };
format ["photo 1: %1", _photos select 0] call _log;
private _ids = _subjects apply { [_x, "id"] call _fnc_pair };
{ ["photo 1: has " + typeOf objectFromNetId _x + " " + _x, _x in _ids] call _fnc_check } forEach _expected;
{ ["photo 1: leaves out " + typeOf objectFromNetId _x + " " + _x, !(_x in _ids)] call _fnc_check } forEach _excluded;
private _others = _ids - _expected;
format ["photo 1: %1 subjects not placed by the probe: %2", count _others, _others apply { typeOf objectFromNetId _x }] call _log;
{
    private _s = _x;
    private _id = [_s, "id"] call _fnc_pair;
    if (_id == netId _truck) then {
        ["photo 1: truck kind vehicle, alive, crew > 0", ([_s, "kind"] call _fnc_pair) == "vehicle" && {([_s, "state"] call _fnc_pair) == "alive"} && {([_s, "crew"] call _fnc_pair) > 0}, str _s] call _fnc_check;
    };
    if (_id == netId _dead) then {
        ["photo 1: dead man kind man, dead, side east", ([_s, "kind"] call _fnc_pair) == "man" && {([_s, "state"] call _fnc_pair) == "dead"} && {([_s, "side"] call _fnc_pair) == "east"}, str _s] call _fnc_check;
    };
    if (_id == netId (_men select 0)) then {
        ["photo 1: living man kind man, alive, side east, grid 8 digits", ([_s, "kind"] call _fnc_pair) == "man" && {([_s, "state"] call _fnc_pair) == "alive"} && {([_s, "side"] call _fnc_pair) == "east"} && {count ([_s, "grid"] call _fnc_pair) == 8}, str _s] call _fnc_check;
    };
} forEach _subjects;

// 4. Photo 2, same view.
["photo 2"] call _fnc_shoot;
["photo 2: no new roll", (call _fnc_filmCount) == _after && {count (call _fnc_rolls) == 1}] call _fnc_check;
["photo 2: no new photo", count (_roll get "photos") == 1, str count (_roll get "photos")] call _fnc_check;

// 5. Kill one, photo 3.
(_men select 1) setDamage 1;
sleep 4;
private _bodyView = [_viewCode, netId (_men select 1)] call _fnc_ask;
if (isNil "_bodyView") then { _bodyView = ["no answer"] };
["control: the man killed for photo 3 is in frame and in view", (_bodyView select 0) isEqualTo true, str _bodyView] call _fnc_check;
["photo 3"] call _fnc_shoot;
_photos = _roll get "photos";
["photo 3: a second photo", count _photos == 2, str count _photos] call _fnc_check;
if (count _photos == 2) then {
    private _s3 = [_photos select 1, "subjects"] call _fnc_pair;
    format ["photo 3: %1", _photos select 1] call _log;
    private _mine = _s3 select { ([_x, "id"] call _fnc_pair) in _expected };
    ["photo 3: only the newly dead man among the probe's subjects", count _mine == 1 && {([_mine select 0, "id"] call _fnc_pair) == netId (_men select 1)} && {([_mine select 0, "state"] call _fnc_pair) == "dead"}, str _mine] call _fnc_check;
};

// 6. Turn-in.
private _rollId = _roll get "id";
[_table, player] call RW_fnc_itTurnIn;
sleep 4;
private _result = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["probe_recon_it", []];
private _turnIns = [_result, "turnIns"] call _fnc_pair;
if (isNil "_turnIns") then { _turnIns = [] };
["turn-in recorded", count _turnIns == 1, str count _turnIns] call _fnc_check;
if (_turnIns isNotEqualTo []) then {
    private _last = _turnIns select (count _turnIns - 1);
    format ["turn-in: %1", _last] call _log;
    private _recon = [_last, "reconPhotos"] call _fnc_pair;
    ["turn-in: 2 recon photos", !isNil "_recon" && {count _recon == 2}, if (isNil "_recon") then { "none" } else { str count _recon }] call _fnc_check;
    ["turn-in: no photographs", ([_last, "photographs"] call _fnc_pair) isEqualTo []] call _fnc_check;
    ["turn-in: film not counted as intel", ([_last, "items"] call _fnc_pair) isEqualTo [], str ([_last, "items"] call _fnc_pair)] call _fnc_check;
};
["turn-in: roll no longer tracked", !(_rollId in (missionNamespace getVariable ["RW_photograph_rolls", createHashMap]))] call _fnc_check;
["turn-in: film gone from the client", (call _fnc_filmCount) == 0] call _fnc_check;

// 7. Two photos at once with no roll.
_before = call _fnc_filmCount;
["player setDir 0; [player] call RW_fnc_phShot; [player] call RW_fnc_phShot; true"] call _fnc_ask;
sleep 4;
["two photos at once: one roll on the client", (call _fnc_filmCount) == _before + 1, format ["%1 -> %2", _before, call _fnc_filmCount]] call _fnc_check;
["two photos at once: one roll tracked", count (call _fnc_rolls) == 1, str count (call _fnc_rolls)] call _fnc_check;

// 8. Photograph objective.
private _settings = [createHashMapFromArray [
    ["debug", true], ["spawnMode", "timer"], ["spawnDelay", 0],
    ["sentryChance", 0], ["patrolChance", 0], ["outerPatrolChance", 0], ["smellHints", false], ["clearRadius", 0]
], "probe_recon_ph"] call RW_fnc_phParseSettings;
["probe_recon_ph", _pos vectorAdd [0, 60, 0], _settings] call RW_fnc_phCreate;
private _t = time;
private _target = objNull;
waitUntil {
    sleep 1;
    _target = (nearestObjects [_pos vectorAdd [0, 60, 0], [_settings get "targetClass"], 10]) param [0, objNull];
    (!isNull _target && {!isNil { _target getVariable "RW_photograph" }}) || {time - _t > 60}
};
["objective target spawned and marked", !isNull _target] call _fnc_check;
sleep 3;
["objective photo"] call _fnc_shoot;
private _objective = _target getVariable ["RW_photograph_objective", createHashMap];
private _rolls8 = call _fnc_rolls;
["objective photo: on the roll the player carries, no new roll", count _rolls8 == 1 && {(_objective getOrDefault ["film", ""]) == ((_rolls8 select 0) get "id")}, format ["film %1, rolls %2", _objective getOrDefault ["film", "?"], _rolls8 apply { _x get "id" }]] call _fnc_check;
["objective photo: photoTaken", _objective getOrDefault ["photoTaken", false]] call _fnc_check;
[_table, player] call RW_fnc_itTurnIn;
sleep 4;
["objective turned in: photographed", (_objective getOrDefault ["status", ""]) == "photographed", _objective getOrDefault ["status", ""]] call _fnc_check;
_result = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["probe_recon_it", []];
_turnIns = [_result, "turnIns"] call _fnc_pair;
if (!isNil "_turnIns" && {count _turnIns >= 2}) then {
    private _last = _turnIns select (count _turnIns - 1);
    format ["turn-in 2: %1", _last] call _log;
    ["turn-in 2: photographs has the objective", "probe_recon_ph" in ([_last, "photographs"] call _fnc_pair)] call _fnc_check;
} else {
    ["turn-in 2 recorded", false] call _fnc_check;
};

// An export written now carries both turn-ins, so the run folder's RPT has reconPhotos as the backend reads them.
["admin"] call RW_fnc_exportLog;
"export written to the server RPT (RW EXPORT, source admin)" call _log;

{ _x hideObjectGlobal false } forEach _hidden;
["disableUserInput false; true"] call _fnc_ask;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
"done" call _log;

/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated (0.9.36): foliage and the reasons given for a photo that does not
    count (RW_fnc_phShot, RW_fnc_phPlants, RW_fnc_phPhoto). Uses the RW_Test mission on Tien Giang.

    A Photograph objective with no defenders stands 60 m north of the player. The terrain objects around are hidden for
    the probe and shown again at the end. Plants of the map's own models are put between the two as simple objects.
    1. Plants: lines through trees and bushes of the map. Every model hit must be taken for a plant.
    2. Far: nothing in between, but the photo distance set to 40 m. No film, and the message says too far away.
    3. One plant: an enemy soldier is put beside the target, and a plant model is looked for that hides both by the old
       rule (no point in frame 40% visible) on the client's own view. Control: without such a plant, 4 proves nothing.
    4. The photo through that plant counts for the objective, and the soldier is not recorded.
    5. Far again: the site is photographed already, so the message says that and not too far away.
    6. Film thrown away, then a row of the same plant. Control: 4 to 6 on the line with the fewest. The photo counts.
       Film thrown away again and the row made longer. Control: more than 6 on every line. No film, and the message says
       too much foliage.
    7. A wall, then a wall with a plant in front: no film, and the message names neither foliage nor distance.
    8. For information: 300 lines of 25 to 100 m through the map's forest, by the old rule and by plants in the way.

    The SOG camera is not used: the probe calls RW_fnc_phShot as the camera's event handler does.
    A script cannot read a hint back (probe_photofoliage_ded1) and screenshots leave the interface out (ded2). So the
    messages are checked with the build's own fn_phPhoto.sqf, run with its two sending lines replaced by a recorder and
    with the arguments the client sent for that photo. Which reason the client gave stands in the "RW Photograph miss"
    lines: far, far, foliage, then empty twice. The generic message of 7 is one the client shows by itself.
    The client ignores mouse and keyboard during the probe, so nobody at the PC can turn the camera.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about
    2 to 4 minutes. Client code is sent as strings, because the runner rewrites the word player outside them.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner RWT_tp;
private _fails = 0;
private _checks = 0;
private _film = "rw_inv_film_roll";

private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};
// Runs code (a string) on the client with _this = _args and returns its result, or "no answer" after 40 s. Each question
// has a number, so an answer that comes in late is not taken for the answer to a later question.
private _fnc_ask = {
    params ["_code", ["_args", []]];
    missionNamespace setVariable ["RWP_answer", nil];
    private _number = (missionNamespace getVariable ["RWP_question", 0]) + 1;
    missionNamespace setVariable ["RWP_question", _number];
    [[_code, _args, _number], {
        params ["_code", "_args", "_number"];
        private _r = _args call compile _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r, _number], { if ((_this select 1) == RWP_question) then { RWP_answer = _this select 0 } }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 40} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 40 s" call _log; "no answer" };
    RWP_answer
};
private _inFrameCode =
    "private _fnc_in = { "
        + "private _s = worldToScreen ASLToAGL _this; "
        + "_s isNotEqualTo [] && {(_s select 0) >= safeZoneX} && {(_s select 0) <= safeZoneX + safeZoneW} && {(_s select 1) >= safeZoneY} && {(_s select 1) <= safeZoneY + safeZoneH} "
    + "}; "
    + "private _object = objectFromNetId _this; "
    + "private _eye = eyePos player; ";
// What the client's view has of the target with net ID _this: [points in frame, best visibility of any of them, plants on
// the line to each inner point in frame (-1 when something else is on it)].
private _targetCode = _inFrameCode
    + "(boundingBoxReal _object) params ['_min', '_max']; "
    + "private _centre = (_min vectorAdd _max) vectorMultiply 0.5; "
    + "private _half = (_max vectorDiff _min) vectorMultiply 0.5; "
    + "private _fnc_points = { "
        + "private _scale = _this; "
        + "private _points = [_centre]; "
        + "{ private _a = _x; { private _b = _x; { _points pushBack (_centre vectorAdd [(_half select 0) * _a * _scale, (_half select 1) * _b * _scale, (_half select 2) * _x * _scale]) } forEach [-1, 1] } forEach [-1, 1] } forEach [-1, 1]; "
        + "(_points apply { _object modelToWorldVisualWorld _x }) select { _x call _fnc_in } "
    + "}; "
    + "private _inner = 0.6 call _fnc_points; "
    + "private _all = (1 call _fnc_points) + _inner; "
    + "private _best = 0; "
    + "{ _best = _best max ([player, 'VIEW', _object] checkVisibility [_eye, _x]) } forEach _all; "
    + "[count _all, (round (100 * _best)) / 100, _inner apply { [_eye, _x, player, _object] call RW_fnc_phPlants }] ";
// The same for the soldier with net ID _this, by the rule for men: [points in frame, best visibility of any of them].
private _manCode = _inFrameCode
    + "private _points = [eyePos _object, aimPos _object, (getPosASL _object) vectorAdd [0, 0, 0.3]] select { _x call _fnc_in }; "
    + "private _best = 0; "
    + "{ _best = _best max ([player, 'VIEW', _object] checkVisibility [_eye, _x]) } forEach _points; "
    + "[count _points, (round (100 * _best)) / 100] ";

format ["dedicated %1, test player %2, rwVersion %3", isDedicated, name RWT_tp, getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (isNil "RW_fnc_phPlants") exitWith { "RESULT FAIL (this build has no RW_fnc_phPlants)" call _log; "done" call _log };

["disableUserInput true; true"] call _fnc_ask;

// ---- The test place: dry, with the ground in clear view out to 60 m north, and few buildings to hide.
private _types = ["TREE", "SMALL TREE", "BUSH", "HOUSE", "BUILDING", "WALL", "FENCE", "ROCK", "ROCKS", "HIDE", "STONE"];
private _pos = [];
private _bestScore = 1e9;
{
    private _p = _x select 0;
    _p set [2, 0];
    private _eye = (AGLToASL _p) vectorAdd [0, 0, 1.6];
    if (surfaceIsWater _p || {surfaceIsWater (_p vectorAdd [0, 60, 0])}) then { continue };
    if (([[-4, 60], [0, 60], [4, 60], [5, 57]] findIf { terrainIntersectASL [_eye, (AGLToASL (_p vectorAdd [_x select 0, _x select 1, 0])) vectorAdd [0, 0, 0.5]] }) != -1) then { continue };
    if ((_p nearEntities [["CAManBase", "LandVehicle"], 100]) isNotEqualTo []) then { continue };
    if ((RW_hb_areas findIf { (_p distance2D (_x select 1)) < ((_x select 3) + 120) }) != -1) then { continue };
    private _score = 1000 * count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], ["HOUSE", "BUILDING", "WALL", "FENCE"], 70])
        + count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], _types, 70]);
    if (_score < _bestScore) then { _bestScore = _score; _pos = _p };
} forEach (selectBestPlaces [getPosATL RWT_tp, 3000, "meadow - houses - sea", 30, 60]);
if (_pos isEqualTo []) exitWith { "RESULT FAIL (found no dry place with a clear view north)" call _log; "done" call _log };
private _hidden = (nearestTerrainObjects [_pos vectorAdd [0, 30, 0], _types, 70]) select { !isObjectHidden _x };
{ _x hideObjectGlobal true } forEach _hidden;
format ["test place %1, hid %2 terrain objects", _pos, count _hidden] call _log;

// ---- 1. The map's own trees and bushes: one of each model near the test place, with a line through each.
private _models = createHashMap;  // model path: [terrain object, height of its origin above the ground, its box]
{
    private _path = toLower ((getModelInfo _x) select 1);
    if (_path != "" && {!(_path in _models)} && {!isObjectHidden _x}) then {
        private _world = getPosWorld _x;
        _models set [_path, [_x, (_world select 2) - getTerrainHeightASL _world, boundingBoxReal _x]];
    };
} forEach (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH"], 1000, false]);
{
    private _at = getPosWorld (_y select 0);
    {
        private _z = (getTerrainHeightASL _at) + _x;
        {
            [[(_at select 0) - (_x select 0), (_at select 1) - (_x select 1), _z], [(_at select 0) + (_x select 0), (_at select 1) + (_x select 1), _z]] call RW_fnc_phPlants;
        } forEach [[3, 0], [0, 3], [2, 2], [-2, 2]];
    } forEach [0.4, 1.2, 2.5, 5];
} forEach _models;
private _judged = missionNamespace getVariable ["RW_photograph_plantModels", createHashMap];
private _hit = (keys _models) select { _x in _judged };
private _wrong = _hit select { !(_judged get _x) };
["1 every tree and bush model hit is taken for a plant", count _hit >= 5 && {_wrong isEqualTo []}, format ["%1 models, %2 hit, wrong %3", count _models, count _hit, _wrong]] call _fnc_check;
format ["not hit, so not checked: %1", (keys _models) - _hit] call _log;
format ["not plants, hit on the way: %1", (keys _judged) select { !(_judged get _x) }] call _log;

// ---- The objective.
private _settings = [createHashMapFromArray [
    ["debug", true], ["spawnMode", "timer"], ["spawnDelay", 0],
    ["sentryChance", 0], ["patrolChance", 0], ["outerPatrolChance", 0], ["smellHints", false], ["clearRadius", 0]
], "probe_foliage"] call RW_fnc_phParseSettings;
["probe_foliage", _pos vectorAdd [0, 60, 0], _settings] call RW_fnc_phCreate;
private _t = time;
private _target = objNull;
waitUntil {
    sleep 1;
    _target = (nearestObjects [_pos vectorAdd [0, 60, 0], [_settings get "targetClass"], 15]) param [0, objNull];
    (!isNull _target && {!isNil { _target getVariable "RW_photograph" }}) || {time - _t > 60}
};
private _site = _target getVariable ["RW_photograph_objective", createHashMap];
if (count _site == 0) exitWith { { _x hideObjectGlobal false } forEach _hidden; "RESULT FAIL (the objective did not spawn)" call _log; "done" call _log };

private _props = [];
private _fnc_clear = { { deleteVehicle _x } forEach _props; _props = [] };
// Puts a plant of the map's model _path on the ground at _offset from the player, as high as the map has it.
private _fnc_plant = {
    params ["_path", "_offset"];
    private _at = _pos vectorAdd _offset;
    private _plant = createSimpleObject [_path, [_at select 0, _at select 1, (getTerrainHeightASL _at) + ((_models get _path) select 1)]];
    _plant setPosWorld [_at select 0, _at select 1, (getTerrainHeightASL _at) + ((_models get _path) select 1)];
    _plant setDir random 360;
    _props pushBack _plant;
};
private _fnc_stand = { [format ["player setPosATL %1; player setVelocity [0, 0, 0]; player setDir 0; player switchCamera 'INTERNAL'; sleep 1.2; true", _pos]] call _fnc_ask };
// The client's view: [bearing, pitch], both 0 when it looks level and north.
private _viewCode = "private _v = getCameraViewDirection player; [round ((_v select 0) atan2 (_v select 1)), round asin (_v select 2)] ";
private _fnc_look = {
    call _fnc_stand;
    private _view = [_targetCode, netId _target] call _fnc_ask;
    if (_view isEqualType [] && {count _view == 3}) then { _view } else { [0, 1, []] }
};
// Fewest plants on any line with nothing else on it, or -1.
private _fnc_fewest = { private _n = _this select { _x > 0 }; if (_n isEqualTo []) then { -1 } else { selectMin _n } };
private _fnc_filmCount = { ["{ _x == 'rw_inv_film_roll' } count magazines player"] call _fnc_ask };
private _fnc_rolls = { values (missionNamespace getVariable ["RW_photograph_rolls", createHashMap]) };
private _fnc_shoot = {
    call _fnc_stand;
    ["[player] call RW_fnc_phShot; true"] call _fnc_ask;
    sleep 3;
    format ["%1: photo taken", _this] call _log;
};
// The build's fn_phPhoto.sqf with the messages recorded in RWP_told instead of sent, and no film given.
RWP_fnc_told = { RWP_told pushBack (_this select 0) };
RWP_fnc_toldFilm = { RWP_told pushBack (_this select 2) };
private _source = preprocessFileLineNumbers "\rw_core\functions\fn_phPhoto.sqf";
private _patched = (_source regexReplace ["remoteExec \[""hint"", _unit\]/g", "call RWP_fnc_told"])
    regexReplace ["remoteExec \[""RW_fnc_phFilm"", _unit\]/g", "call RWP_fnc_toldFilm"];
["control: the message code is the build's own, with every sending line replaced", count _source > 1000 && {!("remoteExec" in _patched)} && {"RWP_fnc_told;" in _patched} && {"RWP_fnc_toldFilm;" in _patched}, format ["%1 characters", count _source]] call _fnc_check;
private _photo = compile _patched;
// Target the photo shows, [target, reason] when it only came close, and the message the player must get.
private _fnc_message = {
    params ["_label", "_shownTarget", "_miss", "_expected"];
    RWP_told = [];
    [_shownTarget, RWT_tp, [], 0, [0, 0, 0], _miss] call _photo;
    [format ["%1: the message", _label], RWP_told isEqualTo [_expected], str RWP_told] call _fnc_check;
};
private _fnc_throwAway = {
    [format ["player removeMagazines '%1'; true", _film]] call _fnc_ask;
    RW_photograph_rolls = createHashMap;
    sleep 1;
};
call _fnc_throwAway;
sleep 3;

// ---- 2. Far.
private _view = call _fnc_look;
private _level = [_viewCode] call _fnc_ask;
["control: the client looks level and north", _level isEqualType [] && {abs (_level select 0) <= 3} && {abs (_level select 1) <= 5}, str _level] call _fnc_check;
["2 control: the target is in frame and in clear view", (_view select 0) > 0 && {(_view select 1) >= 0.4}, str _view] call _fnc_check;
_target setVariable ["RW_photograph", 40, true];
sleep 1;
"2 far" call _fnc_shoot;
["2 far", objNull, [_target, "far"], "The objective is too far away. Move closer."] call _fnc_message;
["2 far: no film", (call _fnc_filmCount) isEqualTo 0 && {(_site get "film") == ""}, _site get "film"] call _fnc_check;
_target setVariable ["RW_photograph", 150, true];

// ---- 3. One plant that hides the target and a soldier beside it by the old rule.
private _group = createGroup [east, true];
private _man = _group createUnit ["O_hssn_pavn65_rifleman_sks", _pos vectorAdd [5, 57, 0], [], 0, "CAN_COLLIDE"];
_man setPosATL (_pos vectorAdd [5, 57, 0]);
removeAllWeapons _man;
{ _man disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"];
_man setDir 180;
_man setUnitPos "UP";
sleep 2;
call _fnc_stand;
private _manView = [_manCode, netId _man] call _fnc_ask;
["3 control: the soldier is in view without plants", _manView isEqualType [] && {(_manView select 1) >= 0.4}, str _manView] call _fnc_check;
// Wide and leafy down to the ground: bushes and small trees, the widest first.
private _sorted = [];
{
    (_y select 2) params ["_min", "_max"];
    private _width = ((_max select 0) - (_min select 0)) min ((_max select 1) - (_min select 1));
    private _height = (_max select 2) - (_min select 2);
    if (_width >= 2 && {_width <= 12} && {_height >= 2} && {_height <= 14}) then { _sorted pushBack [_width, _x] };
} forEach _models;
_sorted sort false;
private _path = "";
private _tried = 0;
{
    if (_tried >= 30) exitWith {};
    _tried = _tried + 1;
    call _fnc_clear;
    [_x select 1, [0, 8, 0]] call _fnc_plant;
    sleep 1;
    _view = call _fnc_look;
    _manView = [_manCode, netId _man] call _fnc_ask;
    private _n = (_view select 2) call _fnc_fewest;
    if (_tried <= 8) then { format ["plant %1: target %2, soldier %3", _x select 1, _view, _manView] call _log };
    if ((_view select 0) > 0 && {(_view select 1) < 0.4} && {_n >= 1} && {_n <= 2} && {_manView isEqualType []} && {(_manView select 1) < 0.4}) exitWith { _path = _x select 1 };
} forEach _sorted;
["3 control: one plant hides both by the old rule", _path != "", format ["%1, try %2 of %3, target %4, soldier %5", _path, _tried, count _sorted, _view, _manView]] call _fnc_check;
if (_path == "") exitWith {
    call _fnc_clear;
    deleteVehicle _man;
    { _x hideObjectGlobal false } forEach _hidden;
    format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
    "RESULT FAIL (no plant model hides the target, so the rest was not tested)" call _log;
    "done" call _log
};

// ---- 4. The photo through one plant.
// The message first: once the real photo is taken, the site counts as photographed. What it started is undone again.
["4 one plant", _target, [], "You have a photo of the objective. Take the film to an intel turn-in point."] call _fnc_message;
_site set ["film", ""];
RWT_tp setVariable ["RW_photograph_pending", nil];
"4 one plant" call _fnc_shoot;
private _rolls = call _fnc_rolls;
["4 one plant: the photo counts for the objective", count _rolls == 1 && {(_site get "film") == ((_rolls select 0) get "id")} && {(call _fnc_filmCount) isEqualTo 1}, format ["film %1, rolls %2", _site get "film", count _rolls]] call _fnc_check;
["4 one plant: the soldier behind it is not recorded", _rolls isNotEqualTo [] && {!((netId _man) in str ((_rolls select 0) get "photos"))}, str (_rolls apply { _x get "photos" })] call _fnc_check;

// ---- 5. Far, with the site photographed already.
call _fnc_clear;
_target setVariable ["RW_photograph", 40, true];
sleep 1;
"5 far, already photographed" call _fnc_shoot;
["5 far, already photographed", objNull, [_target, "far"], "This site has already been photographed."] call _fnc_message;
_target setVariable ["RW_photograph", 150, true];

// ---- 6. Many plants. The soldier goes, so a photo that does not count leaves no film at all.
deleteVehicle _man;
call _fnc_throwAway;
private _n = -1;
// Adds plants to the row until the line with the fewest has at least _this.
private _fnc_grow = {
    while { _n < _this && {count _props < 40} } do {
        private _i = count _props;
        [_path, [[0, -1, 1] select (_i % 3), 8 + _i * 1.1, 0]] call _fnc_plant;
        sleep 1;
        _view = call _fnc_look;
        _n = (_view select 2) call _fnc_fewest;
    };
};
4 call _fnc_grow;
["6 control: 4 to 6 plants on the clearest line, hidden by the old rule", _n >= 4 && {_n <= 6} && {(_view select 1) < 0.4}, format ["%1 plants placed, %2", count _props, _view]] call _fnc_check;
"6 a few more plants" call _fnc_shoot;
_rolls = call _fnc_rolls;
["6 a few more plants: the photo counts, and the lost film freed the site", count _rolls == 1 && {(_site get "film") == ((_rolls select 0) get "id")}, format ["film %1, rolls %2", _site get "film", count _rolls]] call _fnc_check;
call _fnc_throwAway;
7 call _fnc_grow;
["6 control: more than 6 plants on every line", _n > 6 && {(_view select 1) < 0.4} && {!(-1 in (_view select 2))}, format ["%1 plants placed, %2", count _props, _view]] call _fnc_check;
"6 many plants" call _fnc_shoot;
["6 many plants", objNull, [_target, "foliage"], "There is too much foliage in front of the objective."] call _fnc_message;
["6 many plants: no film, and the lost film freed the site", (call _fnc_filmCount) isEqualTo 0 && {(_site get "film") == ""}, _site get "film"] call _fnc_check;

// ---- 7. A wall, then a wall behind a plant.
call _fnc_clear;
private _fnc_wall = {
    private _at = _pos vectorAdd [0, 12, 0];
    private _wall = createVehicle ["Land_HBarrier_Big_F", _at, [], 0, "CAN_COLLIDE"];
    _wall setDir 0;
    _wall setPosATL [_at select 0, _at select 1, 0];
    _props pushBack _wall;
};
{
    _x params ["_label", "_withPlant"];
    call _fnc_clear;
    call _fnc_wall;
    if (_withPlant) then { [_path, [0, 7, 0]] call _fnc_plant };
    sleep 1;
    _view = call _fnc_look;
    [format ["%1 control: the wall is on every line", _label], (_view select 0) > 0 && {(_view select 1) < 0.4} && {((_view select 2) call _fnc_fewest) == -1}, str _view] call _fnc_check;
    _label call _fnc_shoot;
    [_label, objNull, [], "Nothing of note in this photo."] call _fnc_message;
    [format ["%1: no film", _label], (call _fnc_filmCount) isEqualTo 0 && {(_site get "film") == ""}, _site get "film"] call _fnc_check;
} forEach [["7 wall", false], ["7 wall behind a plant", true]];
call _fnc_clear;

// ---- 8. For information: how often the map's forest spoils a photo, by the old rule and by plants in the way.
private _forest = ((selectBestPlaces [_pos, 3000, "forest + trees - sea - houses", 50, 12]) apply { _x select 0 }) select { !surfaceIsWater _x };
// Two bands by length, up to 50 m and up to 100 m: [lines, pass the old rule, something solid, hidden by the old rule
// with 1, 2, ... 10 and over 10 plants].
private _bands = [[0, 0, 0, []], [0, 0, 0, []]];
{ _x set [3, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]] } forEach _bands;
if (_forest isNotEqualTo []) then {
    for "_i" from 1 to 800 do {
        private _length = 25 + random 75;
        private _a = (selectRandom _forest) getPos [random 40, random 360];
        private _b = _a getPos [_length, random 360];
        private _from = [_a select 0, _a select 1, (getTerrainHeightASL _a) + 1.6];
        private _to = [_b select 0, _b select 1, (getTerrainHeightASL _b) + 1.5];
        if (terrainIntersectASL [_from, _to]) then { continue };
        private _band = _bands select (_length > 50);
        _band set [0, (_band select 0) + 1];
        private _plants = [_from, _to] call RW_fnc_phPlants;
        if (([objNull, "VIEW"] checkVisibility [_from, _to]) >= 0.4) then { _band set [1, (_band select 1) + 1]; continue };
        if (_plants < 1) then { _band set [2, (_band select 2) + 1]; continue };
        private _slot = (_plants min 11) - 1;
        (_band select 3) set [_slot, ((_band select 3) select _slot) + 1];
        if (_i % 20 == 0) then { sleep 0.1 };
    };
};
{
    format ["8 forest, %1 m: %2 lines, %3 pass the old rule, %4 have something solid, hidden by 1, 2 ... 10 and over 10 plants: %5",
        ["25 to 50", "50 to 100"] select _forEachIndex, _x select 0, _x select 1, _x select 2, _x select 3] call _log;
} forEach _bands;

_level = [_viewCode] call _fnc_ask;
["control: the client still looks level and north at the end", _level isEqualType [] && {abs (_level select 0) <= 3} && {abs (_level select 1) <= 5}, str _level] call _fnc_check;
["disableUserInput false; true"] call _fnc_ask;
{ _x hideObjectGlobal false } forEach _hidden;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
(["RESULT PASS", "RESULT FAIL"] select (_fails > 0)) call _log;
"done" call _log;

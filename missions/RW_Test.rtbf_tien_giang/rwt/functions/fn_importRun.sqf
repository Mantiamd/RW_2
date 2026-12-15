/*
    Server: unattended IMPORT-mode run for the E2E harness (see TEST_HARNESS.md). Runs in single player, or on a
    dedicated server. Started by initServer.sqf when rwt\autorun.txt exists and starts with "import". The runner writes
    that flag into its run copy of this mission, never into RW_2.

    Waits for Campaign Core to finish loading rw_import.txt, visits each instruction's grid (standing next to it, not
    on it), attributes the RW warnings raised to instruction ids, writes the export to the RPT in chunks, then ends
    the mission. Every line is "RWT IMPORT ...", "RWT EXPORT ..." or "RWT AUTO ..." written with diag_log text.

    The test player is the one who gets moved around: the local player in single player, else the first BLUFOR player
    to connect (RW systems react to real players, so an AI stand-in would leave many of them silent).
*/
if (!isServer) exitWith {};

private _visit = 25;
private _log = { diag_log text _this };
// A server RPT holds many runs, so the runner's run id marks where this one starts.
if (fileExists "rwt\runid.txt") then {
    // Spaces, tabs and line ends stripped.
    format ["RWT RUN ID %1", ((loadFile "rwt\runid.txt") splitString (toString [32, 9, 10, 13])) joinString ""] call _log;
};
format ["RWT AUTO start at %1 s", round time] call _log;

// ---- Performance sampling (rwt\perf.txt, TEST_HARNESS.md section 10): longer visits and RWT PERF lines. Without
// the file nothing here runs and the visits stay 25 s.
private _perfOn = fileExists "rwt\perf.txt";
private _perf = createHashMap;
if (_perfOn) then {
    private _parsedPerf = parseSimpleArray loadFile "rwt\perf.txt";
    if (isNil "_parsedPerf" || {!(_parsedPerf isEqualType [])}) then {
        "RWT PERF ERROR - - : rwt\perf.txt is not valid array text, so the defaults are used" call _log;
    } else {
        {
            if (_x isEqualType [] && {count _x >= 2} && {(_x select 0) isEqualType ""} && {(_x select 1) isEqualType 0}) then {
                _perf set [toLower (_x select 0), (_x select 1) max 0];
            } else {
                format ["RWT PERF ERROR - - : entry %1 is not [key, number]", _forEachIndex + 1] call _log;
            };
        } forEach _parsedPerf;
    };
    _visit = _perf getOrDefault ["dwell", _visit];
};
private _contactVisit = _perf getOrDefault ["contactdwell", 25];
private _sampleEvery = (_perf getOrDefault ["sample", 5]) max 1;
// Lowest FPS since the last RWT PERF line. diag_fpsMin covers only the last few frames, so it is polled.
RWT_perfMin = 1000;
if (_perfOn) then { [] spawn { while { true } do { RWT_perfMin = RWT_perfMin min diag_fpsMin; sleep 0.5 } } };

private _tp = objNull;
if (hasInterface && {!isMultiplayer}) then {
    _tp = player;
} else {
    "RWT IMPORT WAITING for a BLUFOR player to connect (up to 600 s)" call _log;
    private _until = time + 600;
    waitUntil {
        sleep 2;
        private _ready = allPlayers select { alive _x && {side group _x == west} && {!(_x isKindOf "HeadlessClient_F")} };
        if (_ready isNotEqualTo []) then { _tp = _ready select 0 };
        !isNull _tp || {time > _until}
    };
    if (!isNull _tp) then { format ["RWT IMPORT TESTPLAYER %1 (%2)", name _tp, groupId group _tp] call _log };
};
private _noPlayer = isNull _tp;
private _fnc_protect = {
    // allowDamage and moveOut need the unit to be local, which a connected player is only on their own machine.
    [_tp, false] remoteExec ["allowDamage", _tp];
    _tp setVariable ["RWT_god", true, true];
    _tp setVariable ["ace_medical_allowDamage", false, true];
};
if (!_noPlayer) then { call _fnc_protect };
private _tpUid = if (_noPlayer) then { "" } else { getPlayerUID _tp };
private _visiting = "-";
// A test player who died (drowned at a river site, say) and respawned is a new unit. Without this the runner kept
// moving the old body around and nothing near the later visits spawned. Finds the new unit, protects it again and
// logs RWT IMPORT TESTPLAYER DIED. Waits up to 60 s for the respawn.
private _fnc_testPlayer = {
    if (alive _tp) exitWith {};
    format ["RWT IMPORT TESTPLAYER DIED %1 : the test player was dead at grid %2 before the next move", _visiting,
        [getPosATL _tp] call RW_fnc_posToGrid] call _log;
    private _until = time + 60;
    waitUntil {
        sleep 1;
        private _again = if (hasInterface && {!isMultiplayer}) then { [player] } else {
            allPlayers select { alive _x && {getPlayerUID _x isEqualTo _tpUid} }
        };
        if (_again isNotEqualTo [] && {alive (_again select 0)}) then { _tp = _again select 0 };
        alive _tp || {time > _until}
    };
    if (alive _tp) then {
        call _fnc_protect;
        format ["RWT IMPORT TESTPLAYER %1 (%2) again after a respawn", name _tp, groupId group _tp] call _log;
    } else {
        format ["RWT IMPORT TESTPLAYER DIED %1 : no living test player after 60 s", _visiting] call _log;
    };
};
// A dry spot on the map near _center, preferably _distance away. Ground no more than 0.5 m below sea level counts as
// dry (a flooded paddy is fine to stand in; a river is not). Searches rings out to 600 m; [] when there is none.
private _fnc_dryNear = {
    params ["_center", ["_distance", 30]];
    private _ws = worldSize;
    private _fnc_ok = {
        _this params ["_px", "_py"];
        _px > 5 && {_py > 5} && {_px < _ws - 5} && {_py < _ws - 5} && {getTerrainHeightASL [_px, _py] > -0.5}
    };
    private _target = _center getPos [_distance, random 360];
    private _safe = [_target, 0, 150, 2, 0, 0.5, 0, [], [_target, _target]] call BIS_fnc_findSafePos;
    if (_safe call _fnc_ok) exitWith { [_safe select 0, _safe select 1, 0] };
    private _found = [];
    {
        private _r = _x;
        private _start = random 360;
        for "_a" from 0 to 345 step 15 do {
            private _p = _center getPos [_r, _start + _a];
            if (_p call _fnc_ok) exitWith { _found = [_p select 0, _p select 1, 0] };
        };
        if (_found isNotEqualTo []) exitWith {};
    } forEach ([_distance] + ([50, 100, 150, 200, 300, 450, 600] select { _x > _distance }));
    _found
};
private _fnc_moveTo = {
    params ["_pos"];
    call _fnc_testPlayer;
    if (vehicle _tp != _tp) then { [_tp] remoteExec ["moveOut", _tp]; sleep 1 };
    _tp setPosATL _pos;
};

// Campaign Core sets this even when the import fails.
private _deadline = time + 60;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_core_importDone", false]) || {time > _deadline} };

private _warnings = { missionNamespace getVariable ["RW_core_warnings", []] };
// "Logistics Route 'L04_LR_Trail' stage 3 ..." -> "Logistics Route". TBC: RW_fnc_warn has no source field yet.
private _source = {
    private _i = _this find " '";
    if (_i > 0 && {_i <= 40}) then { _this select [0, _i] } else { "RW" }
};

// ---- Read the import the same way Campaign Core does.
private _raw = loadFile "rw_import.txt";
private _parsed = if (_raw isEqualTo "") then { nil } else { parseSimpleArray _raw };
private _import = if (isNil "_parsed") then { nil } else { [_parsed] call RW_fnc_pairsToHashMap };
private _header = if (isNil "_import") then { nil } else { [_import getOrDefault ["header", []]] call RW_fnc_pairsToHashMap };
private _instructions = if (isNil "_import") then { [] } else { _import getOrDefault ["instructions", []] };
if !(_instructions isEqualType []) then { _instructions = [] };

private _campaignId = if (isNil "_header") then { "-" } else { _header getOrDefault ["campaignId", "-"] };
private _cycle = if (isNil "_header") then { -1 } else { _header getOrDefault ["cycle", -1] };
// Campaign Core sets RW_core_cycle only once the header was accepted.
private _accepted = !isNil "RW_core_cycle";

private _status = [];   // [id, type, status, [warnings], detail]
private _windows = [];  // [id, firstWarningIndex, lastWarningIndexExclusive]

// ---- Directives (rwt\directives.txt): scripted outcomes applied during the tour, so the export carries hits.
// Each is [verb, target]. destroy/kill/complete act on an instruction id right after its visit; contact acts on a
// grid after the tour, as do emplace, sensor, die, bag, ron and ronmove. Every directive logs one DIRECTIVE OK or FAIL line, checked against the instruction's result.
private _directives = [];
if (fileExists "rwt\directives.txt") then {
    private _parsedDirectives = parseSimpleArray loadFile "rwt\directives.txt";
    if (isNil "_parsedDirectives" || {!(_parsedDirectives isEqualType [])}) then {
        "RWT DIRECTIVE FAIL - - : rwt\directives.txt is not valid array text" call _log;
    } else {
        {
            if (_x isEqualType [] && {count _x >= 2} && {(_x select 0) isEqualType ""} && {(_x select 1) isEqualType ""}) then {
                _directives pushBack [toLower (_x select 0), _x select 1, false];
            } else {
                format ["RWT DIRECTIVE FAIL - - : entry %1 is not [verb, target]", _forEachIndex + 1] call _log;
            };
        } forEach _parsedDirectives;
    };
};

// The tags RW systems put on what they spawn. A tag holds the system's record (a hashmap with "id"), or an array
// whose first item is that record (Static Defense crews, captives).
private _unitTags = ["RW_footPatrol", "RW_tp_patrol", "RW_areaPatrol", "RW_tracker", "RW_na_site", "RW_wy_site", "RW_camp", "RW_convoy",
    "RW_boatRoute", "RW_mq_zone", "RW_rf_zone", "RW_staticDefense", "RW_objective", "RW_lr_route", "RW_captive"];
private _objectTags = ["RW_destroy", "RW_destroyComms", "RW_objective", "RW_photograph_objective", "RW_wiretap_objective"];
private _fnc_record = {
    params ["_thing", "_tags", "_id"];
    private _hit = 0;
    {
        private _v = _thing getVariable [_x, 0];
        if (_v isEqualType [] && {_v isNotEqualTo []}) then { _v = _v select 0 };
        if (_v isEqualType createHashMap && {(_v getOrDefault ["id", ""]) isEqualTo _id}) exitWith { _hit = _v };
    } forEach _tags;
    _hit
};
// The system's own record for an id: from the lists RW keeps, else from anything it spawned. 0 when not found.
private _fnc_findRecord = {
    params ["_id"];
    private _lists = [];
    { _lists append (missionNamespace getVariable [_x, []]) } forEach ["RW_ds_sites", "RW_dc_sites", "RW_bl_objectives", "RW_sr71_objectives"];
    { private _map = missionNamespace getVariable [_x, createHashMap]; _lists append ((keys _map) apply { _map get _x }) } forEach ["RW_soilSample_objectives"];
    // A Photograph objective whose film is on a tracked roll (RW_2 0.9.27 rolls hold several objectives).
    { _lists append (_x getOrDefault ["objectives", []]) } forEach values (missionNamespace getVariable ["RW_photograph_rolls", createHashMap]);
    private _i = _lists findIf { _x isEqualType createHashMap && {(_x getOrDefault ["id", ""]) isEqualTo _id} };
    if (_i > -1) exitWith { _lists select _i };
    private _found = 0;
    {
        _found = [_x, _unitTags + _objectTags, _id] call _fnc_record;
        if (_found isEqualType createHashMap) exitWith {};
    } forEach (allMissionObjects "");
    _found
};
// One "RWT PERF <phase> <id> <type> : key=value ..." line of the server's own figures. _full adds the object count,
// which walks every object. "own" is what carries this instruction id's tag, found as the kill directive finds it.
private _fnc_perf = {
    params ["_phase", "_id", "_type", ["_full", false]];
    private _scripts = 0;
    { _scripts = _scripts + _x } forEach diag_activeScripts;
    private _vals = [
        ["t", round time], ["fps", round diag_fps], ["fpsMin", round (RWT_perfMin min diag_fps)],
        ["ai", count (allUnits select { !isPlayer _x })], ["groups", count allGroups],
        ["vehicles", count (vehicles select { _x isKindOf "AllVehicles" })], ["dead", count allDeadMen], ["scripts", _scripts]
    ];
    if (_full) then { _vals pushBack ["objects", count (allMissionObjects "")] };
    _vals pushBack ["players", count (allPlayers select { !(_x isKindOf "HeadlessClient_F") })];
    if (_id != "-" && {_type != "contact"}) then {
        private _own = allUnits select { ([_x, _unitTags, _id] call _fnc_record) isEqualType createHashMap };
        private _ownGroups = [];
        { _ownGroups pushBackUnique group _x } forEach _own;
        private _ownVehicles = vehicles select {
            _x isKindOf "AllVehicles" && {((crew _x) findIf { _x in _own } > -1) || {([_x, _unitTags + _objectTags, _id] call _fnc_record) isEqualType createHashMap}}
        };
        _vals pushBack ["own", format ["%1/%2/%3", count _own, count _ownGroups, count _ownVehicles]];
    };
    private _line = format ["RWT PERF %1 %2 %3 :", _phase, _id, _type];
    // toFixed keeps large counts out of scientific notation.
    { _line = _line + format [" %1=%2", _x select 0, if ((_x select 1) isEqualType 0) then { (_x select 1) toFixed 0 } else { _x select 1 }] } forEach _vals;
    _line call _log;
    RWT_perfMin = 1000;
};
// ---- Screenshots (rwt\screenshots.txt, written by test-run.ps1 -Screenshots): at the end of each instruction's
// visit the test player's machine takes one picture of what that instruction spawned: its densest group, from a low
// camera 15 to 30 m off, or a high one 10 to 18 m off and 8 m up, with a clear line where one exists. With nothing
// tagged as its own, the untagged AI within 150 m of the site; with none of those, the site itself. An instruction with
// a composition gets its composition instead, whole, from 40 degrees above. Trees and bushes in the way are hidden on
// the test player's machine for the picture only. Every instruction with a grid gets a picture. Logs
// "RWT SHOT <id> <type> : ...". Night pictures use night vision.
private _shotsOn = fileExists "rwt\screenshots.txt";
private _shotIndex = 0;
private _shotSeen = [];
private _fnc_shot = {
    params ["_id", "_type", "_anchor", ["_comp", []]];
    if (!_shotsOn || {isNull _tp}) exitWith {};
    private _units = allUnits select { alive _x && {!isPlayer _x} && {([_x, _unitTags, _id] call _fnc_record) isEqualType createHashMap} };
    private _vehicles = vehicles select {
        _x isKindOf "AllVehicles" && {((crew _x) findIf { _x in _units } > -1) || {([_x, _unitTags + _objectTags, _id] call _fnc_record) isEqualType createHashMap}}
    };
    private _things = _units + _vehicles;
    private _objects = 0;
    private _framing = "its own";
    // Objectives without men or vehicles of their own (a cache, a radio, a crash site): their tagged objects.
    if (_things isEqualTo []) then {
        private _tagged = (allMissionObjects "") select { ([_x, _objectTags + _unitTags, _id] call _fnc_record) isEqualType createHashMap };
        _objects = count _tagged;
        _things = _tagged;
    };
    // Systems that don't tag what they spawn (traffic, ambushes, ambience): the untagged AI and vehicles within
    // 150 m of the site. Anything another instruction tagged is left out.
    if (_things isEqualTo []) then {
        private _fnc_untagged = { private _t = _this; (_unitTags + _objectTags) findIf { !isNil { _t getVariable _x } } < 0 };
        private _nearUnits = (allUnits select { alive _x && {!isPlayer _x} && {_x distance2D _anchor < 150} && {_x call _fnc_untagged} });
        private _nearVehicles = vehicles select {
            _x isKindOf "AllVehicles" && {alive _x} && {_x distance2D _anchor < 150} && {((crew _x) findIf { _x in _nearUnits } > -1) || {_x call _fnc_untagged && {(crew _x) isNotEqualTo []}}}
        };
        _units = _nearUnits; _vehicles = _nearVehicles;
        _things = _nearUnits + _nearVehicles;
        if (_things isNotEqualTo []) then { _framing = "untagged AI within 150 m of the site" };
    };
    // An instruction with a composition: its objects, which the systems don't tag. Found by class near the grid; the
    // cluster with the most of them, nearest the grid on a tie, leaving out objects an earlier picture framed.
    private _compObjects = [];
    if (_comp isEqualType [] && {_comp isNotEqualTo []}) then {
        private _classes = [];
        private _reach = 0;
        {
            if (_x isEqualType [] && {count _x >= 2} && {(_x select 0) isEqualType ""}) then {
                _classes pushBackUnique (_x select 0);
                private _o = _x select 1;
                if (_o isEqualType [] && {count _o >= 2}) then { _reach = _reach max (vectorMagnitude [_o select 0, _o select 1, 0]) };
            };
        } forEach _comp;
        if (_classes isEqualTo []) exitWith {};
        private _found = (nearestObjects [_anchor, _classes, _reach + 150, true]) select { !(_x in _shotSeen) && {!isObjectHidden _x} };
        if (_found isEqualTo []) exitWith {};
        private _span = (_reach * 2) + 5;
        private _seed = _found select 0;
        private _bestN = -1;
        {
            private _p = _x;
            private _n = { _x distance2D _p <= _span } count _found;
            if (_n > _bestN) then { _bestN = _n; _seed = _p };
        } forEach _found;
        _compObjects = _found select { _x distance2D _seed <= _span };
        private _sum = [0, 0, 0];
        { _sum = _sum vectorAdd (getPosATL _x) } forEach _compObjects;
        private _mid = _sum vectorMultiply (1 / count _compObjects);
        _compObjects = _compObjects select { _x distance2D _mid <= _reach + 5 };
    };
    if (_compObjects isNotEqualTo []) then {
        _things = _compObjects;
        _framing = format ["its composition (%1 object(s) found for %2 entries)", count _compObjects, count _comp];
        _shotSeen append _compObjects;
    };
    // Nothing near either (skipped, or spawns only on contact): a picture of the site itself.
    private _siteOnly = _things isEqualTo [];
    if (_siteOnly) then { _framing = "the site only, nothing it spawned was on the map" };
    // Frames the densest group: the thing with the most others within 25 m, and those others. A low camera
    // 15 to 30 m off, about head height, so men under the canopy are in view.
    private _group = [];
    private _center = +_anchor;
    private _spread = 0;
    private _hasVehicle = false;
    if (_compObjects isNotEqualTo []) then {
        // The whole composition: its middle, and its reach including each object's own size.
        _group = _compObjects;
        private _sum = [0, 0, 0];
        { _sum = _sum vectorAdd (getPosATL _x) } forEach _group;
        _center = _sum vectorMultiply (1 / count _group);
        { _spread = _spread max ((_x distance2D _center) + (((boundingBoxReal _x select 2) / 2) min 10)) } forEach _group;
        _hasVehicle = (_group findIf { _x isKindOf "AllVehicles" }) > -1;
    };
    if (!_siteOnly && {_compObjects isEqualTo []}) then {
        private _focus = _things select 0;
        private _best = -1;
        {
            private _p = _x;
            private _n = { _x distance2D _p < 25 } count _things;
            if (_n > _best) then { _best = _n; _focus = _p };
        } forEach _things;
        _group = _things select { _x distance2D _focus < 25 };
        private _sum = [0, 0, 0];
        { _sum = _sum vectorAdd (getPosATL _x) } forEach _group;
        _center = _sum vectorMultiply (1 / count _group);
        { _spread = _spread max (_x distance2D _center) } forEach _group;
        _hasVehicle = (_group findIf { _x in _vehicles }) > -1;
    };
    _center = [_center select 0, _center select 1, 0];
    // Two rings of eight camera spots, the player's side first: a low ring 15 to 30 m off at about head height, then
    // a high ring 10 to 18 m off and 8 m up, looking down over the undergrowth. A spot is clear when no surface and no
    // tree or bush stands near its line to the group (leaves are mostly missing from the view geometry, so the
    // vegetation along the line is counted from the terrain objects). The first clear spot is used, else the one
    // with the least vegetation in the way, then the farthest first obstruction.
    private _distLow = (((_spread * 1.5) + ([12, 18] select _hasVehicle)) max 15) min 30;
    private _distHigh = ((_spread + ([8, 12] select _hasVehicle)) max 10) min 18;
    private _rings = [[_distLow, [3, 5] select _hasVehicle, "low"], [_distHigh, [8, 10] select _hasVehicle, "high"]];
    // A composition is seen whole from one ring 40 degrees above it, far enough out to fit its reach in the picture.
    if (_compObjects isNotEqualTo []) then {
        private _slant = ((_spread * 1.8) + 8) min 120;
        _rings = [[_slant * cos 40, _slant * sin 40, "oblique"]];
    };
    // A composition is looked at from the south first, then clockwise (south-west, west...), the same every run, so
    // runs can be compared; facing the player first changed its pictures from run to run with the same code
    // (compshots_reframe_ded8 and ded9). Anything else is looked at from the player's side first.
    private _first = call {
        if (_compObjects isNotEqualTo []) exitWith { 180 };
        if ((_tp distance2D _center) > 5) exitWith { _center getDir _tp };
        random 360
    };
    private _target = AGLToASL (_center vectorAdd [0, 0, 1]);
    // Trees and bushes within reach of the 2D line from _p to the group, skipping the last 2 m by the group. Bushes
    // count only where the line passes lower than 3 m above the ground.
    private _fnc_foliage = {
        params ["_p"];
        private _a = [_p select 0, _p select 1, 0];
        private _b = [_center select 0, _center select 1, 0];
        private _len = _a distance2D _b;
        if (_len < 0.1) exitWith { 0 };
        private _mid = (_a vectorAdd _b) vectorMultiply 0.5;
        private _n = 0;
        {
            private _o = getPosATL _x;
            private _ab = _b vectorDiff _a;
            private _t = ((([_o select 0, _o select 1, 0] vectorDiff _a) vectorDotProduct _ab) / (_len * _len)) max 0 min 1;
            private _near = _a vectorAdd (_ab vectorMultiply _t);
            private _off = _near distance2D _o;
            private _fromGroup = (1 - _t) * _len;
            if (_fromGroup > 2) then {
                private _isBush = (toUpperANSI str (getModelInfo _x select 0)) find "BUSH" > -1 || {(boundingBoxReal _x select 2) < 4};
                private _lineH = ((_p select 2) * (1 - _t)) + (1 * _t);
                if (_isBush) then {
                    if (_off < 1.5 && {_lineH < 3}) then { _n = _n + 1 };
                } else {
                    if (_off < 2.5) then { _n = _n + 1 };
                };
            };
        } forEach (nearestTerrainObjects [_mid, ["TREE", "SMALL TREE", "BUSH"], (_len / 2) + 3, false, true]);
        _n
    };
    // The composition's own trees and bushes (a camp built as a tree island, say). The picture shows them as built;
    // when there are any, a second picture, _layout, hides them as well, so what stands under them shows.
    private _ownVeg = _compObjects select {
        private _c = toLowerANSI typeOf _x;
        !(_c regexMatch ".*(_prop_|burned|embers|wreck).*")
        && {(_c regexMatch "^land_vn_[tb]_.*") || {_c regexMatch ".*(tree|bush|bamboo|palm|arundo).*"}}
    };
    // With its own trees, the as-built picture is taken from the side where most of the rest of the composition shows
    // past their crowns (compshots_reframe_ded6: hvt_1_7's two big trees hid its whole camp from the side it got).
    // The hit test above skips the composition's objects and leaves are mostly missing from the view geometry, so
    // each crown is taken as a ball in the upper part of the tree's bounding box. Bigger objects count for more.
    private _crowns = _ownVeg apply {
        private _bb = boundingBoxReal _x;
        _bb params ["_mn", "_mx"];
        private _h = (_mx select 2) - (_mn select 2);
        [_x modelToWorldWorld [((_mn select 0) + (_mx select 0)) / 2, ((_mn select 1) + (_mx select 1)) / 2, (_mn select 2) + (_h * 0.65)],
            ((((_mx select 0) - (_mn select 0)) max ((_mx select 1) - (_mn select 1))) / 2) * 0.9]
    };
    private _others = (_compObjects - _ownVeg) apply { [_x modelToWorldWorld [0, 0, 0], (((boundingBoxReal _x) select 2) min 10) max 0.5] };
    private _othersAll = 0;
    { _othersAll = _othersAll + (_x select 1) } forEach _others;
    private _fnc_seen = {
        params ["_p"];
        private _a = AGLToASL _p;
        private _n = 0;
        {
            _x params ["_q", "_w"];
            private _ab = _q vectorDiff _a;
            private _ll = _ab vectorDotProduct _ab;
            private _blocked = _ll > 0.01 && {(_crowns findIf {
                _x params ["_c", "_r"];
                private _t = (((_c vectorDiff _a) vectorDotProduct _ab) / _ll) max 0 min 1;
                (_t < 0.98) && {((_a vectorAdd (_ab vectorMultiply _t)) distance _c) < _r}
            }) > -1};
            if (!_blocked) then { _n = _n + _w };
        } forEach _others;
        _n
    };
    private _seenBest = -1;
    private _eye = [];
    private _dist = 0;
    private _height = 0;
    private _ringName = "";
    private _clearBest = -1;
    private _vegBest = 1e6;
    private _clearFound = false;
    private _hitWhat = "";
    {
        _x params ["_rDist", "_rHeight", "_rName"];
        // From the oblique ring the trees and bushes in the way are hidden anyway (RWT_fnc_clearView), so there the
        // spot whose first surface in the line is farthest out wins: a tall stalk right by the camera (hvt_1_5) is
        // something the hiding may not catch.
        private _oblique = _rName isEqualTo "oblique";
        for "_k" from 0 to 7 do {
            private _p = _center getPos [_rDist, _first + _k * 45];
            _p set [2, _rHeight];
            private _hits = (lineIntersectsSurfaces [AGLToASL _p, _target, objNull, objNull, true, 8, "VIEW", "FIRE"]) select { !((_x select 2) in _group) && {!((_x select 3) in _group)} };
            private _clear = if (_hits isEqualTo []) then { 1e6 } else { (AGLToASL _p) distance ((_hits select 0) select 0) };
            private _veg = [_p] call _fnc_foliage;
            private _better = if (_oblique) then {
                _clear > _clearBest || {_clear == _clearBest && {_veg < _vegBest}}
            } else {
                _veg < _vegBest || {_veg == _vegBest && {_clear > _clearBest}}
            };
            if (_better) then {
                _vegBest = _veg; _clearBest = _clear; _eye = _p; _dist = _rDist; _height = _rHeight; _ringName = _rName;
                // What the first surface belongs to, for the log: its class, or a terrain object's model.
                _hitWhat = if (_hits isEqualTo []) then { "" } else {
                    private _h = (_hits select 0) select 3;
                    if (isNull _h) then { _h = (_hits select 0) select 2 };
                    if (isNull _h) then { "?" } else { [typeOf _h, (getModelInfo _h) select 0] select (typeOf _h isEqualTo "") }
                };
            };
            if (_hits isEqualTo [] && {_veg == 0 || {_oblique}}) exitWith { _clearFound = true };
        };
        if (_clearFound) exitWith {};
    } forEach _rings;
    // With its own trees, the side picked above is kept unless another side with nothing at all in its line shows
    // clearly more of the rest of the composition past those trees (at least a fifth of it, by size, more). Moving
    // on every small gain or tie brought near bamboo stalks and worse framings into other pictures
    // (compshots_reframe_ded7).
    private _seenFirst = -1;
    if (_crowns isNotEqualTo [] && {_ringName isEqualTo "oblique"}) then {
        _seenFirst = [_eye] call _fnc_seen;
        _seenBest = _seenFirst;
        private _alt = [];
        for "_k" from 0 to 7 do {
            private _p = _center getPos [_dist, _first + _k * 45];
            _p set [2, _height];
            private _hits = (lineIntersectsSurfaces [AGLToASL _p, _target, objNull, objNull, true, 8, "VIEW", "FIRE"]) select { !((_x select 2) in _group) && {!((_x select 3) in _group)} };
            if (_hits isEqualTo []) then {
                private _seen = [_p] call _fnc_seen;
                if (_seen >= _seenFirst + (_othersAll * 0.2) && {_seen > _seenBest}) then { _seenBest = _seen; _alt = _p };
            };
        };
        if (_alt isNotEqualTo []) then { _eye = _alt; _clearFound = true; _hitWhat = "" };
    };
    _shotIndex = _shotIndex + 1;
    private _file = format ["rw_shot_%1_%2.png", (["", "0"] select (_shotIndex < 10)) + str _shotIndex, _id];
    missionNamespace setVariable ["RWT_shotDone", false];
    missionNamespace setVariable ["RWT_shotHidden", 0];
    private _clearR = if (_compObjects isNotEqualTo []) then { _spread + 2 } else { 0 };
    private _layout = if (_ownVeg isEqualTo []) then { "" } else { (_file select [0, count _file - 4]) + "_layout.png" };
    // On the test player's machine only, and only for the pictures: the trees and bushes in the camera's view, and
    // with a composition every one over it, are hidden (RWT_fnc_clearView), then shown again. Ones the site had
    // already hidden (clearRadius) stay hidden.
    // Every object of the composition is kept: its grass clumps and logs belong in the as-built picture as much as
    // its trees (compshots_reframe_ded5 lost them when only the trees were kept).
    [[_file, _center, _eye, _clearR, _layout, _ownVeg, _compObjects], {
        params ["_file", "_center", "_eye", "_clearR", "_layout", "_ownVeg", "_compObjects"];
        private _hide = [_eye, [_center select 0, _center select 1, 1], _clearR, _compObjects] call RWT_fnc_clearView;
        private _cam = "camera" camCreate _eye;
        _cam camSetTarget [_center select 0, _center select 1, 1];
        _cam cameraEffect ["internal", "back"];
        _cam camCommit 0;
        if (sunOrMoon < 0.3) then { camUseNVG true };
        sleep 2;
        screenshot _file;
        sleep 1;
        if (_layout isNotEqualTo "") then {
            private _own = _ownVeg select { !isNull _x && {!isObjectHidden _x} };
            { _x hideObject true } forEach _own;
            sleep 1;
            screenshot _layout;
            sleep 1;
            { _x hideObject false } forEach _own;
        };
        camUseNVG false;
        _cam cameraEffect ["terminate", "back"];
        camDestroy _cam;
        { _x hideObject false } forEach _hide;
        [[count _hide], { missionNamespace setVariable ["RWT_shotHidden", _this select 0]; missionNamespace setVariable ["RWT_shotDone", true] }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _tp];
    private _until = time + 20;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWT_shotDone", false]) || {time > _until} };
    format ["RWT SHOT %1 %2 : %3%4, showing %5; %6 unit(s), %7 vehicle(s), %8 object(s); framed %9 of them, spread %10 m, %11 camera %12 m out and %13, %14; %15 tree(s) or bush(es) hidden for the picture%16",
        _id, _type, _file, ["", " (no answer from the client)"] select !(missionNamespace getVariable ["RWT_shotDone", false]),
        _framing, count _units, count _vehicles, _objects, count _group, round _spread, _ringName, round _dist, format ["%1 m up, on bearing %2 from it (180 = south)", round _height, round (_center getDir _eye)],
        // Counted before any are hidden: how the view would be without RWT_fnc_clearView.
        if (_clearFound) then { "clear view before hiding" } else {
            format ["before hiding %1 tree(s) or bush(es) in the way, %2", _vegBest, ["first surface hit " + str round _clearBest + " m out (" + _hitWhat + ")", "no surface hit"] select (_clearBest >= 1e6)]
        }, missionNamespace getVariable ["RWT_shotHidden", 0],
        if (_layout isEqualTo "") then { "" } else { format ["; %1 percent of the rest of the composition (by size) shows past its own trees%4; layout picture %2 also hides the composition's own %3 tree(s) or bush(es)", round (100 * _seenBest / (_othersAll max 0.01)), _layout, count _ownVeg, if (_seenBest > _seenFirst) then { format [" (moved from the first side, where %1 percent shows)", round (100 * _seenFirst / (_othersAll max 0.01))] } else { "" }] }] call _log;
};
// Waits _secs. With perf sampling on, writes a line of _phase every _sampleEvery seconds meanwhile.
private _fnc_dwell = {
    params ["_secs", "_id", "_type", ["_phase", "sample"]];
    if (!_perfOn) exitWith { sleep _secs };
    private _end = time + _secs;
    while { time < _end - 0.5 } do {
        sleep (_sampleEvery min (_end - time));
        [_phase, _id, _type] call _fnc_perf;
    };
};
private _fnc_result = {
    private _r = [(missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_this, []]] call RW_fnc_pairsToHashMap;
    if (isNil "_r") then { createHashMap } else { _r }
};
// Makes the test player their group's leader, as RON's leader actions need. Waits up to 10 s; true when they lead.
private _fnc_leadGroup = {
    if (leader group _tp == _tp) exitWith { true };
    [group _tp, _tp] remoteExec ["selectLeader", groupOwner group _tp];
    private _until = time + 10;
    waitUntil { sleep 0.25; leader group _tp == _tp || {time > _until} };
    leader group _tp == _tp
};
// Sends [test player] to a server function from the test player's own machine, as an ACE action of theirs would,
// then gives the server 4 s to act on it.
private _fnc_askAsTp = {
    params ["_fn"];
    [[_tp, _fn], { params ["_u", "_fn"]; [_u] remoteExec [_fn, 2] }] remoteExec ["spawn", _tp];
    sleep 4;
};
// The bodies the die directive left: [target, remains id, body]. The bag directive bags one of them.
private _died = [];
// The remains result's row for an id as a hashmap, or an empty one.
private _fnc_remainsRow = {
    params ["_id", ["_list", "remains"]];
    private _rows = ("remains" call _fnc_result) getOrDefault [_list, []];
    private _i = _rows findIf {
        private _m = [_x] call RW_fnc_pairsToHashMap;
        !isNil "_m" && {(_m getOrDefault ["id", ""]) isEqualTo _id}
    };
    if (_i < 0) exitWith { createHashMap };
    [_rows select _i] call RW_fnc_pairsToHashMap
};
private _fnc_applyDirective = {
    params ["_verb", "_target"];
    private _ok = false;
    private _detail = "";
    switch (_verb) do {
        case "destroy": {
            // Destroyed through the target's own Killed handler, so the objective completes the normal way.
            private _objects = (allMissionObjects "") select {
                alive _x && {!(_x isKindOf "CAManBase")} && {([_x, _objectTags, _target] call _fnc_record) isEqualType createHashMap}
            };
            { _x setDamage 1 } forEach _objects;
            sleep 3;
            private _r = _target call _fnc_result;
            private _s = _r getOrDefault ["status", "-"];
            _ok = _objects isNotEqualTo [] && {_s in ["destroyed", "eliminated"]};
            _detail = format ["%1 object(s) destroyed, export status=%2", count _objects, _s];
            if (_objects isEqualTo []) then { _detail = format ["nothing spawned to destroy (export status=%1)", _s] };
        };
        case "kill": {
            // Killed through each unit's own Killed handler, so the system counts the losses itself.
            private _units = allUnits select { alive _x && {!isPlayer _x} && {([_x, _unitTags, _target] call _fnc_record) isEqualType createHashMap} };
            { _x setDamage 1 } forEach _units;
            sleep 3;
            private _r = _target call _fnc_result;
            private _kia = _r getOrDefault ["kia", -1];
            private _s = _r getOrDefault ["status", "-"];
            _ok = _units isNotEqualTo [] && {(_kia >= count _units) || {_s in ["wiped", "failed", "eliminated"]}};
            _detail = format ["%1 unit(s) killed, export kia=%2 groupSize=%3 status=%4", count _units, _kia, _r getOrDefault ["groupSize", "-"], _s];
            if (_units isEqualTo []) then { _detail = format ["no living units spawned for it (export kia=%1)", _kia] };
        };
        case "complete": {
            private _record = [_target] call _fnc_findRecord;
            if !(_record isEqualType createHashMap && {"completeStatus" in _record}) exitWith {
                _detail = "no objective with a completed state found for it";
            };
            // The fields the player's own steps would have set, then RW's shared completion code.
            private _clock = format ["%1:%2", floor dayTime, floor ((dayTime - floor dayTime) * 60)];
            switch (_record get "type") do {
                case "photograph": {
                    _record set ["photoTaken", true];
                    _record set ["photoTakenBy", groupId group _tp];
                    _record set ["photoTakenAt", [["clock", _clock], ["seconds", round time]]];
                };
                case "sr71": { _record set ["boxFound", true] };
                case "wiretap": { { _x setVariable ["RW_wiretap_state", "retrieved", true] } forEach (_record getOrDefault ["poles", []]) };
                // A rescue means the people were brought out: the pilot, the HVT and every living prisoner are marked
                // extracted, so the report doesn't say a completed rescue left them behind (SOG campaign e2e
                // 20261206_175418, brightlight_3_1). Their own checks stop once they're extracted.
                case "brightlight": { _record set ["pilotState", "extracted"] };
                case "hvt": { _record set ["hvtState", "extracted"] };
            };
            if ((_record get "type") in ["brightlight", "hvt", "pow"]) then {
                private _by = groupId group _tp;
                {
                    if ((_x get "state") != "dead") then { _x set ["state", "extracted"]; _x set ["extractedBy", _by] };
                } forEach (_record getOrDefault ["prisoners", []]);
                {
                    private _c = _x getVariable ["RW_captive", []];
                    if (_c isNotEqualTo [] && {(((_c select 0) get "id") isEqualTo (_record get "id"))} && {((_c select 1) get "state") != "dead"}) then {
                        (_c select 1) set ["state", "extracted"];
                        (_c select 1) set ["extractedBy", _by];
                    };
                } forEach allUnits;
            };
            [_record, groupId group _tp] call RW_fnc_objectiveComplete;
            sleep 1;
            private _s = (_target call _fnc_result) getOrDefault ["status", "-"];
            _ok = _s isEqualTo (_record get "completeStatus");
            _detail = format ["%1 completed, export status=%2", _record get "type", _s];
        };
        case "contact": {
            // A 10-digit grid is cut to the 8-digit square it falls in.
            private _grid = _target;
            if (count _grid == 10) then { _grid = (_grid select [0, 4]) + (_grid select [5, 4]) };
            private _pos = if (count _grid == 8) then { [_grid] call RW_fnc_gridToPos } else { [] };
            if (_pos isEqualTo []) exitWith { _detail = "not an 8- or 10-digit grid on this map" };
            if (_perfOn) then { ["before", _target, "contact", true] call _fnc_perf };
            private _dry = [_pos, 30] call _fnc_dryNear;
            if (_dry isEqualTo []) then { _dry = _pos getPos [30, random 360] };
            [_dry] call _fnc_moveTo;
            private _groups = allGroups select { side _x == east && {!isNull leader _x} && {(leader _x) distance2D _pos < 800} };
            { _x reveal [_tp, 4] } forEach _groups;
            [_contactVisit, _target, "contact"] call _fnc_dwell;
            if (_perfOn) then { ["after", _target, "contact", true] call _fnc_perf };
            _ok = _groups isNotEqualTo [];
            _detail = format ["revealed the player to %1 OPFOR group(s) within 800 m", count _groups];
        };
        case "emplace": {
            // The test player places a claymore (clacker) and a mine through ACE next to the grid, on their own
            // machine, so RW Emplaced Munitions records them as a player's (fn_emplace.sqf).
            private _grid = _target;
            if (count _grid == 10) then { _grid = (_grid select [0, 4]) + (_grid select [5, 4]) };
            private _pos = if (count _grid == 8) then { [_grid] call RW_fnc_gridToPos } else { [] };
            if (_pos isEqualTo []) exitWith { _detail = "not an 8- or 10-digit grid on this map" };
            if (isNil "RW_em_tracked") exitWith { _detail = "Emplaced Munitions is not running in this mission" };
            private _safe = [_pos, 20] call _fnc_dryNear;
            if (_safe isEqualTo []) exitWith { _detail = "no dry ground within 600 m to place them on" };
            [_safe] call _fnc_moveTo;
            sleep 3;
            private _before = RW_em_tracked apply { _x select 0 };
            private _place = (getPosATL _tp) getPos [2, getDir _tp];
            private _placedAt = round time;
            if (isMultiplayer) then { [_place] remoteExec ["RWT_fnc_emplace", _tp] } else { [_place] spawn RWT_fnc_emplace };
            sleep 12;
            // Ownership is read from the clacker list a moment after the place event; the export reads it again.
            [allPlayers select { !(_x isKindOf "HeadlessClient_F") }] call RW_fnc_emScan;
            private _new = RW_em_tracked select { !((_x select 0) in _before) };
            private _claymores = _new select { "claymore" in toLower typeOf (_x select 0) };
            private _owned = _claymores select { ((_x select 1) getOrDefault ["owner", ""]) isNotEqualTo "" };
            _ok = count _new >= 2 && {_owned isNotEqualTo []};
            _detail = format ["%1 new tracked munition(s): %2; claymores with an owner %3 of %4", count _new,
                _new apply { format ["%1 %2", typeOf (_x select 0), (_x select 1) getOrDefault ["trigger", "-"]] }, count _owned, count _claymores];
            // Watched until the export, so one that goes off or is deleted on the way is reported then (emplacecheck,
            // before the export below). Rows: [object, target, class, grid, second it went or -1, second placed].
            if (isNil "RWT_emWatch") then {
                RWT_emWatch = [];
                [] spawn {
                    while { isNil "RWT_emWatchDone" } do {
                        { if ((_x select 4) < 0 && {isNull (_x select 0) || {!alive (_x select 0)}}) then { _x set [4, round time] } } forEach RWT_emWatch;
                        sleep 1;
                    };
                };
            };
            { RWT_emWatch pushBack [_x select 0, _target, typeOf (_x select 0), [getPosATL (_x select 0)] call RW_fnc_posToGrid, -1, _placedAt] } forEach _new;
        };
        case "sensor": {
            // The test player plants a MINISID, a relay and a second MINISID next to the grid through Glass's own
            // server event (fn_sensor.sqf). The second MINISID is then recovered the way Glass's ACE action does it,
            // with the player beside it. The export's sensors must hold the other two, planted by the player, and its
            // removed list the recovered one, by the player. Glass must have registered the two and its loop stay off.
            private _grid = _target;
            if (count _grid == 10) then { _grid = (_grid select [0, 4]) + (_grid select [5, 4]) };
            private _pos = if (count _grid == 8) then { [_grid] call RW_fnc_gridToPos } else { [] };
            if (_pos isEqualTo []) exitWith { _detail = "not an 8- or 10-digit grid on this map" };
            if !(missionNamespace getVariable ["RW_sn_ready", false]) exitWith { _detail = "the Sensor System is not running in this mission" };
            private _safe = [_pos, 20] call _fnc_dryNear;
            if (_safe isEqualTo []) exitWith { _detail = "no dry ground within 600 m to plant them on" };
            [_safe] call _fnc_moveTo;
            sleep 3;
            private _before = +RW_sn_tracked;
            private _place = (getPosATL _tp) getPos [2, getDir _tp];
            if (isMultiplayer) then { [_place] remoteExec ["RWT_fnc_sensor", _tp] } else { [_place] spawn RWT_fnc_sensor };
            private _until = time + 15;
            waitUntil { sleep 0.5; count (RW_sn_tracked - _before) >= 3 || {time > _until} };
            private _new = RW_sn_tracked - _before;
            private _recovered = "";
            if (count _new >= 3) then {
                private _last = _new select (count _new - 1);
                _recovered = _last getVariable ["RW_sn_id", ""];
                [(getPosATL _last) getPos [1, 0]] call _fnc_moveTo;
                sleep 1;
                ["GLS_sensorRecover", [_last, _tp]] call CBA_fnc_serverEvent;
                sleep 2;
            };
            [] call RW_fnc_snReport;
            private _result = "sensors" call _fnc_result;
            private _rowMaps = (_result getOrDefault ["sensors", []]) apply {
                private _m = [_x] call RW_fnc_pairsToHashMap;
                if (isNil "_m") then { createHashMap } else { _m }
            };
            private _ids = _rowMaps apply { _x getOrDefault ["id", ""] };
            private _planters = _rowMaps apply { _x getOrDefault ["plantedBy", ""] };
            private _gone = (_result getOrDefault ["removed", []]) apply {
                private _m = [_x] call RW_fnc_pairsToHashMap;
                if (isNil "_m") then { createHashMap } else { _m }
            };
            private _goneRow = _gone findIf { (_x getOrDefault ["id", ""]) isEqualTo _recovered };
            private _goneMap = if (_goneRow > -1) then { _gone select _goneRow } else { createHashMap };
            // Only this directive's own sensors: the export also holds sensors restored from the import.
            private _mine = _rowMaps select { (_x getOrDefault ["id", ""]) in ((_new select { !isNull _x }) apply { _x getVariable ["RW_sn_id", ""] }) };
            private _plantedOk = count _mine == 2 && {(_mine findIf { (_x getOrDefault ["plantedBy", ""]) isNotEqualTo name _tp }) < 0};
            private _removedOk = (_goneMap getOrDefault ["how", ""]) isEqualTo "recovered" && {(_goneMap getOrDefault ["by", ""]) isEqualTo name _tp};
            private _kept = _new select { !isNull _x };
            private _keptIds = _kept apply { _x getVariable ["RW_sn_id", ""] };
            private _glass = (missionNamespace getVariable ["gls_sensor_list", []]) apply { _x select 0 };
            private _registered = { _x in _glass } count _kept;
            private _loopOff = (missionNamespace getVariable ["gls_sensor_pfh", -1]) isEqualTo -1;
            _ok = count _new >= 3 && {_recovered isNotEqualTo ""} && {!(_recovered in _ids)} && {count _kept == 2}
                && {(_keptIds findIf { !(_x in _ids) }) < 0} && {_registered == 2} && {_loopOff} && {_plantedOk} && {_removedOk};
            _detail = format ["%1 new sensor(s) recorded: %2; recovered %3, still in export %4; export ids %5; in Glass's list %6 of %7; Glass loop off %8; export plantedBy %9 (player '%10'); removed row %11",
                count _new, _new apply { if (isNull _x) then { "(recovered)" } else { format ["%1 %2", _x getVariable ["RW_sn_id", "-"], _x getVariable ["RW_sn_type", "-"]] } },
                [_recovered, "none"] select (_recovered isEqualTo ""), _recovered in _ids, _ids, _registered, count _kept, _loopOff,
                _planters, name _tp, [str _goneMap, "none"] select (_goneRow < 0)];
        };
        case "ron": {
            // The test player, as their group's leader, sets a RON next to the grid the way the ACE action does: a
            // request from their own machine, so RON's owner and leader checks run as in play (fn_roTake.sqf).
            private _grid = _target;
            if (count _grid == 10) then { _grid = (_grid select [0, 4]) + (_grid select [5, 4]) };
            private _pos = if (count _grid == 8) then { [_grid] call RW_fnc_gridToPos } else { [] };
            if (_pos isEqualTo []) exitWith { _detail = "not an 8- or 10-digit grid on this map" };
            if !(missionNamespace getVariable ["RW_ro_ready", false]) exitWith { _detail = "the RON System is not running in this mission" };
            private _safe = [_pos, 20] call _fnc_dryNear;
            if (_safe isEqualTo []) exitWith { _detail = "no dry ground within 600 m to set the RON on" };
            [_safe] call _fnc_moveTo;
            if !(call _fnc_leadGroup) exitWith { _detail = "the test player could not be made their group's leader" };
            sleep 3;
            ["RW_fnc_roTake"] call _fnc_askAsTp;
            private _uid = getPlayerUID _tp;
            private _save = RW_ro_saves getOrDefault [_uid, createHashMap];
            private _off = if (_save isEqualTo createHashMap) then { -1 } else { (_save get "pos") distance2D (getPosASL _tp) };
            private _ron = "ron" call _fnc_result;
            private _rows = _ron getOrDefault ["players", []];
            private _inExport = (_rows findIf {
                private _m = [_x] call RW_fnc_pairsToHashMap;
                !isNil "_m" && {(_m getOrDefault ["uid", ""]) isEqualTo _uid}
            }) > -1;
            _ok = _off >= 0 && {_off < 5} && {_inExport};
            _detail = if (_off < 0) then {
                format ["no save for the test player after the request (%1 save(s) in all)", count RW_ro_saves]
            } else {
                format ["saved at grid %1, %2 m from the player, group '%3', in the export's ron rows %4 (%5 row(s))",
                    [ASLToATL (_save get "pos")] call RW_fnc_posToGrid, round _off, _save getOrDefault ["group", "-"], _inExport, count _rows]
            };
        };
        case "ronmove": {
            // The test player, as their group's leader, answers "Yes, move team to RON" (fn_roMove.sqf). The target is
            // "-", or the grid the RON was set at (only reported). Checks they end up on their imported save's spot
            // with its loadout, and that the save is used up. The live loadout goes through the same filter as the save, because
            // ACRE puts its radio-slot flag back on its own after setUnitLoadout.
            if !(missionNamespace getVariable ["RW_ro_ready", false]) exitWith { _detail = "the RON System is not running in this mission" };
            call _fnc_testPlayer;
            if (vehicle _tp != _tp) then { [_tp] remoteExec ["moveOut", _tp]; sleep 1 };
            private _uid = getPlayerUID _tp;
            private _save = RW_ro_imported get _uid;
            if (isNil "_save") exitWith {
                _detail = format ["the import carried no RON save for the test player (%1 imported save(s))", count RW_ro_imported];
            };
            if !(call _fnc_leadGroup) exitWith { _detail = "the test player could not be made their group's leader" };
            private _savePos = _save get "pos";
            private _saveLoadout = _save get "loadout";
            private _from = round ((getPosASL _tp) distance2D _savePos);
            ["RW_fnc_roMove"] call _fnc_askAsTp;
            private _until = time + 10;
            waitUntil {
                sleep 0.5;
                ((getPosASL _tp) distance2D _savePos < 5 && {([getUnitLoadout _tp] call RW_fnc_rdFilterLoadout) isEqualTo _saveLoadout}) || {time > _until}
            };
            private _off = (getPosASL _tp) distance2D _savePos;
            private _gear = ([getUnitLoadout _tp] call RW_fnc_rdFilterLoadout) isEqualTo _saveLoadout;
            private _used = !(_uid in RW_ro_imported);
            _ok = _off < 5 && {_gear} && {_used};
            _detail = format ["moved from %1 m away to %2 m from the saved spot (grid %3), loadout restored %4, save used %5",
                _from, round _off, [ASLToATL _savePos] call RW_fnc_posToGrid, _gear, _used];
            if (!_gear) then {
                // Each loadout slot that differs (0 rifle, 1 launcher, 2 pistol, 3 uniform, 4 vest, 5 backpack,
                // 6 headgear, 7 goggles, 8 binoculars, 9 assigned items), on its own line so the detail stays readable.
                private _now = [getUnitLoadout _tp] call RW_fnc_rdFilterLoadout;
                for "_i" from 0 to ((count _saveLoadout) max (count _now)) - 1 do {
                    private _a = _saveLoadout param [_i, "-"];
                    private _b = _now param [_i, "-"];
                    if !(_a isEqualTo _b) then {
                        // A uniform, vest or backpack is [class, items]: only the items on one side are listed, since
                        // a whole backpack can be longer than an RPT line.
                        if (_i in [3, 4, 5] && {_a isEqualType []} && {_b isEqualType []} && {count _a == 2} && {count _b == 2}) then {
                            format ["RWT RONDIFF slot %1 : saved %2 now %3 || only saved %4 || only now %5", _i, _a select 0, _b select 0,
                                ((_a select 1) - (_b select 1)) select [0, 20], ((_b select 1) - (_a select 1)) select [0, 20]] call _log;
                        } else {
                            format ["RWT RONDIFF slot %1 : saved %2 || now %3", _i, str _a select [0, 400], str _b select [0, 400]] call _log;
                        };
                    };
                };
                _detail = _detail + " (differing slots on the RWT RONDIFF lines above)";
            };
            if (count _target >= 8) then {
                private _g = _target;
                if (count _g == 10) then { _g = (_g select [0, 4]) + (_g select [5, 4]) };
                private _gp = [_g] call RW_fnc_gridToPos;
                if (_gp isNotEqualTo []) then { _detail = _detail + format [", %1 m from grid %2", round (_gp distance2D _savePos), _target] };
            };
        };
        case "die": {
            // The test player is killed next to the grid, outside every Home Base, so the Remains module records his
            // body (fn_rmKilled.sqf). This directive waits for his respawn and protects the new unit itself, so the
            // next move does not log TESTPLAYER DIED. Multiplayer only: in single player the death ends the mission.
            if (!isMultiplayer) exitWith { _detail = "needs a multiplayer run (-Dedicated): in single player the death would end the mission" };
            private _grid = _target;
            if (count _grid == 10) then { _grid = (_grid select [0, 4]) + (_grid select [5, 4]) };
            private _pos = if (count _grid == 8) then { [_grid] call RW_fnc_gridToPos } else { [] };
            if (_pos isEqualTo []) exitWith { _detail = "not an 8- or 10-digit grid on this map" };
            if !(missionNamespace getVariable ["RW_rm_ready", false]) exitWith { _detail = "the Remains module is not running in this mission" };
            private _safe = [_pos, 20] call _fnc_dryNear;
            if (_safe isEqualTo []) exitWith { _detail = "no dry ground within 600 m to die on" };
            private _base = [_safe] call RW_fnc_rmBase;
            if (_base isNotEqualTo "") exitWith { _detail = format ["the spot near the grid is inside Home Base %1's exclusion area, where a death is not recorded", _base] };
            [_safe] call _fnc_moveTo;
            sleep 3;
            private _old = _tp;
            private _spot = getPosATL _old;
            // Undo _fnc_protect on his machine, then kill him from here, as the remains probe does.
            [_old, true] remoteExec ["allowDamage", _old];
            _old setVariable ["RWT_god", false, true];
            _old setVariable ["ace_medical_allowDamage", true, true];
            sleep 1;
            _old setDamage 1;
            private _until = time + 10;
            waitUntil { sleep 0.5; !alive _old || {time > _until} };
            if (alive _old) exitWith {
                call _fnc_protect;
                _detail = "the test player was still alive 10 s after setDamage 1";
            };
            // His respawn is a new unit with the same UID.
            _until = time + 60;
            waitUntil {
                sleep 1;
                private _new = allPlayers select { alive _x && {_x != _old} && {getPlayerUID _x isEqualTo _tpUid} };
                if (_new isNotEqualTo []) then { _tp = _new select 0 };
                _tp != _old || {time > _until}
            };
            private _respawned = _tp != _old;
            if (_respawned) then {
                call _fnc_protect;
                format ["RWT IMPORT TESTPLAYER %1 (%2) again after the die directive", name _tp, groupId group _tp] call _log;
            };
            sleep 3;
            [true] call RW_fnc_rmTick;
            private _i = RW_rm_tracked findIf { (_x get "obj") isEqualTo _old };
            private _entry = if (_i > -1) then { RW_rm_tracked select _i } else { createHashMap };
            private _id = _entry getOrDefault ["id", ""];
            private _off = if (_i > -1) then { (_entry get "pos") distance2D _spot } else { -1 };
            private _row = [_id] call _fnc_remainsRow;
            if (_id isNotEqualTo "") then { _died pushBack [_target, _id, _old] };
            _ok = _respawned && {_id isNotEqualTo ""} && {(_entry get "kind") isEqualTo "body"} && {_off >= 0} && {_off < 5}
                && {(_row getOrDefault ["id", ""]) isEqualTo _id};
            _detail = if (_id isEqualTo "") then {
                format ["died at grid %1, but no remains row was recorded for the body (%2 tracked)", [_spot] call RW_fnc_posToGrid, count RW_rm_tracked]
            } else {
                format ["died at grid %1; remains row %2 %3 %4 at grid %5, %6 m from the death spot, in the export %7; respawned %8",
                    [_spot] call RW_fnc_posToGrid, _id, _entry get "kind", _entry get "unitClass", [_entry get "pos"] call RW_fnc_posToGrid,
                    round _off, count _row > 0, _respawned]
            };
        };
        case "bag": {
            // The test player puts a body an earlier die directive left into an ACE body bag where it lies, from his
            // own machine, as the ACE action does. The target is that die's grid, or "-" for the last one. The row
            // must become a bag with the same id, and stay tracked after ACE deletes the corpse.
            if (!isMultiplayer) exitWith { _detail = "needs a multiplayer run (-Dedicated), as die does" };
            if !(missionNamespace getVariable ["RW_rm_ready", false]) exitWith { _detail = "the Remains module is not running in this mission" };
            private _match = _died select { _target isEqualTo "-" || {(_x select 0) isEqualTo _target} };
            if (_match isEqualTo []) exitWith { _detail = "no earlier die directive left a body for it" };
            (_match select (count _match - 1)) params ["", "_id", "_body"];
            if (isNull _body) exitWith { _detail = format ["the body of %1 is gone", _id] };
            if ((RW_rm_tracked findIf { (_x get "id") isEqualTo _id }) < 0) exitWith { _detail = format ["%1 is no longer tracked", _id] };
            [(getPosATL _body) vectorAdd [1, 0, 0]] call _fnc_moveTo;
            sleep 2;
            [[_tp, _body], { params ["_u", "_b"]; [[_u, _b], "ACE_bodyBagObject"] call ace_medical_treatment_fnc_placeInBodyBagOrGrave }] remoteExec ["spawn", _tp];
            // ACE deletes the corpse on its next cleanup pass once nobody controls it.
            private _until = time + 30;
            waitUntil { sleep 1; isNull _body || {time > _until} };
            sleep 3;
            [true] call RW_fnc_rmTick;
            private _i = RW_rm_tracked findIf { (_x get "id") isEqualTo _id };
            private _entry = if (_i > -1) then { RW_rm_tracked select _i } else { createHashMap };
            private _bag = _entry getOrDefault ["obj", objNull];
            private _row = [_id] call _fnc_remainsRow;
            private _gone = [_id, "removed"] call _fnc_remainsRow;
            _ok = isNull _body && {(_entry getOrDefault ["kind", ""]) isEqualTo "bag"} && {!isNull _bag} && {_bag isKindOf "ACE_bodyBagObject"}
                && {(_bag getVariable ["RW_rm_id", ""]) isEqualTo _id} && {(_row getOrDefault ["kind", ""]) isEqualTo "bag"} && {count _gone == 0};
            _detail = format ["%1: corpse deleted %2; row kind %3, bag %4 at grid %5; export row kind %6; in removed %7",
                _id, isNull _body, _entry getOrDefault ["kind", "-"], typeOf _bag,
                if (isNull _bag) then { "-" } else { [getPosATL _bag] call RW_fnc_posToGrid },
                _row getOrDefault ["kind", "-"], count _gone > 0];
        };
        default { _detail = "unknown verb" };
    };
    format ["RWT DIRECTIVE %1 %2 %3 : %4", ["FAIL", "OK"] select _ok, _verb, _target, _detail] call _log;
};

if (_noPlayer) then {
    "RWT IMPORT ERROR _import - : no player connected" call _log;
} else { if (!_accepted) then {
    private _why = ((call _warnings) apply { _x select 1 }) joinString " || ";
    format ["RWT IMPORT ERROR _import - : Campaign Core rejected the import. %1", _why] call _log;
} else {
    format ["RWT IMPORT LOADED %1 %2 %3 instructions", _campaignId, _cycle, count _instructions] call _log;
    // What Emplaced Munitions put back from the import's emplacedMunitions section, armed, whatever its debug says.
    if (!isNil "RW_em_tracked") then {
        format ["RWT IMPORT EMPLACED %1 munition(s) in place at load: %2", count RW_em_tracked, RW_em_tracked apply {
            format ["%1 %2 at %3 owner '%4' armed %5", typeOf (_x select 0), (_x select 1) getOrDefault ["trigger", "-"],
                [getPosATL (_x select 0)] call RW_fnc_posToGrid, (_x select 1) getOrDefault ["owner", ""], mineActive (_x select 0)]
        }] call _log;
    };

    // What Sensor System put back from the import's sensorSystem section, and whether Glass registered each one.
    if (!isNil "RW_sn_tracked") then {
        private _glass = (missionNamespace getVariable ["gls_sensor_list", []]) apply { _x select 0 };
        format ["RWT IMPORT SENSORS %1 sensor(s) in place at load: %2; Glass loop off %3", count RW_sn_tracked, RW_sn_tracked apply {
            format ["%1 %2 at %3 planted %4 %5 by '%6' in Glass %7", _x getVariable ["RW_sn_id", "-"], _x getVariable ["RW_sn_type", "-"],
                [getPosATL _x] call RW_fnc_posToGrid, _x getVariable ["RW_sn_date", "-"], _x getVariable ["RW_sn_time", "-"],
                _x getVariable ["RW_sn_by", "-"], _x in _glass]
        }, (missionNamespace getVariable ["gls_sensor_pfh", -1]) isEqualTo -1] call _log;
    };

    // What the Remains module put back from the import's remains section: each body or bag with its id, kind, class
    // and grid, or "not placed" for a row it could not create (kept and reported unchanged).
    if (missionNamespace getVariable ["RW_rm_active", false]) then {
        private _until = time + 30;
        waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_rm_ready", false]) || {time > _until} };
        if !(missionNamespace getVariable ["RW_rm_ready", false]) exitWith { "RWT IMPORT REMAINS - : the Remains module was not ready after 30 s" call _log };
        format ["RWT IMPORT REMAINS %1 body/bag(s) in place at load: %2", { !(_x getOrDefault ["missing", false]) } count RW_rm_tracked, RW_rm_tracked apply {
            private _obj = _x get "obj";
            if (_x getOrDefault ["missing", false] || {isNull _obj}) then {
                format ["%1 %2 %3 not placed (row kept at grid %4)", _x get "id", _x get "kind", _x get "class", [_x get "pos"] call RW_fnc_posToGrid]
            } else {
                format ["%1 %2 %3 at %4%5", _x get "id", _x get "kind", typeOf _obj, [getPosATL _obj] call RW_fnc_posToGrid,
                    if ((_x get "kind") isEqualTo "body") then { format [" dead %1", !alive _obj] } else { "" }]
            }
        }] call _log;
    };

    // Warnings raised while the import was being loaded are attributed by id later, or go to _global.
    _windows pushBack ["_load", 0, count (call _warnings)];

    // The load before the tour, with the player still at the start.
    if (_perfOn && {(_perf getOrDefault ["baseline", 0]) > 0}) then { [_perf get "baseline", "-", "-", "baseline"] call _fnc_dwell };

    {
        private _ins = [_x] call RW_fnc_pairsToHashMap;
        if (isNil "_ins") then { _ins = createHashMap };
        private _id = _ins getOrDefault ["id", format ["_index%1", _forEachIndex + 1]];
        private _type = _ins getOrDefault ["type", "-"];
        if !(_id isEqualType "") then { _id = str _id };
        if !(_type isEqualType "") then { _type = str _type };

        if ((_id regexMatch ".*\s.*") || {_id isEqualTo ""}) then {
            _status pushBack [_id regexReplace ["\s", "_"], _type, "ERROR", [], "the id is empty or contains whitespace"];
            continue;
        };

        // The anchor is "grid", or "startGrid", or the first of "sites", at the top level or under "settings".
        private _settings = [_ins getOrDefault ["settings", []]] call RW_fnc_pairsToHashMap;
        if (isNil "_settings") then { _settings = createHashMap };
        private _grid = "";
        {
            private _v = _ins getOrDefault [_x, _settings getOrDefault [_x, ""]];
            // A site is a grid, or [grid, direction, class] (Static Defense guns).
            if (_x == "sites" && {_v isEqualType []} && {_v isNotEqualTo []}) then { _v = _v select 0 };
            if (_v isEqualType [] && {_v isNotEqualTo []}) then { _v = _v select 0 };
            if (_v isEqualType "" && {_v isNotEqualTo ""}) exitWith { _grid = _v };
        } forEach ["grid", "startGrid", "sites"];
        private _pos = [_grid] call RW_fnc_gridToPos;
        if (_pos isEqualTo []) then {
            _status pushBack [_id, _type, "SKIP", [], format ["no valid grid ('%1')", _grid]];
            continue;
        };

        format ["RWT IMPORT BEGIN %1 %2 (%3 of %4) at grid %5", _id, _type, _forEachIndex + 1, count _instructions, _grid] call _log;
        private _first = count (call _warnings);

        // Next to the anchor, not on it: a civilian traffic route refuses to spawn under the player. Waterway Ambience
        // skips its spawn while a player is within its minSpawnDistance of the start (the grid), so the player stands
        // just beyond that, well inside its 1500 m trigger.
        private _standOff = 30;
        if (_type == "waterwayAmbience") then {
            private _min = _ins getOrDefault ["minSpawnDistance", _settings getOrDefault ["minSpawnDistance", 300]];
            if !(_min isEqualType 0) then { _min = 300 };
            _standOff = (_min max 0) + 180;
        };
        // Always on dry ground inside the map: a stand-off in a river drowned the test player on Ham Luong, and one
        // past the map edge left him off the map on Nhuan Phu Tan.
        _visiting = _id;
        private _safe = [_pos, _standOff] call _fnc_dryNear;
        if (_safe isEqualTo []) then {
            format ["RWT IMPORT STANDOFF %1 : no dry ground within 600 m of grid %2, so the player stands at the grid", _id, _grid] call _log;
            _safe = [_pos select 0, _pos select 1, 0];
        };
        if (_perfOn) then { ["before", _id, _type, true] call _fnc_perf };
        [_safe] call _fnc_moveTo;
        [_visit, _id, _type] call _fnc_dwell;
        if (_perfOn) then { ["after", _id, _type, true] call _fnc_perf };
        // Before this instruction's directives, which may kill or destroy what is in the picture.
        private _comp = _ins getOrDefault ["composition", _settings getOrDefault ["composition", []]];
        [_id, _type, _pos, _comp] call _fnc_shot;

        _windows pushBack [_id, _first, count (call _warnings)];
        _status pushBack [_id, _type, "", [], format ["%1 AI within 1500 m, fps %2", count (allUnits select { !isPlayer _x && {_x distance2D _tp < 1500} }), round diag_fps]];

        // This instruction's directives, while the player is still at its site and it has spawned.
        {
            if ((_x select 1) isEqualTo _id && {!((_x select 0) in ["contact", "emplace", "sensor", "die", "bag", "ron", "ronmove"])}) then {
                [_x select 0, _x select 1] call _fnc_applyDirective;
                _x set [2, true];
            };
        } forEach _directives;
    } forEach _instructions;

    { if ((_x select 0) in ["contact", "emplace", "sensor", "die", "bag", "ron", "ronmove"]) then { [_x select 0, _x select 1] call _fnc_applyDirective; _x set [2, true] } } forEach _directives;

    _visiting = "-";
    call _fnc_testPlayer;
    // The load with everything spawned, the player staying where the tour ended.
    if (_perfOn && {(_perf getOrDefault ["settle", 0]) > 0}) then { [_perf get "settle", "-", "-", "settle"] call _fnc_dwell };
}; };
{
    if !(_x select 2) then {
        format ["RWT DIRECTIVE FAIL %1 %2 : no visited instruction has this id", _x select 0, _x select 1] call _log;
    };
} forEach _directives;

// ---- Attribute warnings: a warning naming an id goes to that id; otherwise to the visit it happened in; else _global.
private _all = (call _warnings) apply { _x select 1 };
private _ids = _status apply { _x select 0 };
private _global = [];
{
    private _msg = _x;
    private _index = _forEachIndex;
    private _text = format ["%1: %2", _msg call _source, _msg];
    private _named = _ids select { (_msg find format ["'%1'", _x]) >= 0 || {(_msg find format [" %1 ", _x]) >= 0} };
    if (_named isEqualTo []) then {
        private _window = _windows select { _index >= (_x select 1) && {_index < (_x select 2)} && {(_x select 0) != "_load"} };
        _named = _window apply { _x select 0 };
    };
    if (_named isEqualTo []) then { _global pushBack _text } else {
        { private _i = _ids find _x; ((_status select _i) select 3) pushBack _text } forEach _named;
    };
} forEach _all;

private _counts = createHashMapFromArray [["PASS", 0], ["WARN", 0], ["ERROR", 0], ["SKIP", 0]];
{
    _x params ["_id", "_type", "_state", "_warns", "_detail"];
    if (_state == "") then { _state = ["PASS", "WARN"] select (_warns isNotEqualTo []) };
    _counts set [_state, (_counts get _state) + 1];
    private _rest = if (_warns isNotEqualTo []) then { _warns joinString " || " } else { _detail };
    format ["RWT IMPORT %1 %2 %3 : %4", _state, _id, _type, _rest] call _log;
} forEach _status;
{ format ["RWT IMPORT GLOBALWARN : %1", _x] call _log } forEach _global;

format ["RWT IMPORT summary: %1 pass, %2 warn, %3 error, %4 skip", _counts get "PASS", _counts get "WARN", _counts get "ERROR", _counts get "SKIP"] call _log;

// ---- emplacecheck: every munition an emplace directive placed must still be in place when the export is built.
// One line per emplace target; a munition that went off or was deleted gives WARN with its class, grid and second.
if (!isNil "RWT_emWatch") then {
    RWT_emWatchDone = true;
    private _targets = [];
    { _targets pushBackUnique (_x select 1) } forEach RWT_emWatch;
    {
        private _t = _x;
        private _rows = RWT_emWatch select { (_x select 1) isEqualTo _t };
        { if ((_x select 4) < 0 && {isNull (_x select 0) || {!alive (_x select 0)}}) then { _x set [4, round time] } } forEach _rows;
        private _gone = _rows select { (_x select 4) >= 0 };
        private _kept = format ["%1 of %2 placed munition(s) still in place before the export", count _rows - count _gone, count _rows];
        if (_gone isEqualTo []) then {
            format ["RWT DIRECTIVE OK emplacecheck %1 : %2", _t, _kept] call _log;
        } else {
            format ["RWT DIRECTIVE WARN emplacecheck %1 : %2; gone: %3", _t, _kept, (_gone apply {
                format ["%1 at %2 at %3 s (%4 s after placement)", _x select 2, _x select 3, _x select 4, (_x select 4) - (_x select 5)]
            }) joinString ", "] call _log;
        };
    } forEach _targets;
};

// ---- Export: built by the same function as #rwexport (RW_fnc_exportBuild), without the admin check and the dialog.
private _export = [] call RW_fnc_exportBuild;
// Chunked by character (toArray), so a multi-byte letter is never cut in half.
private _codes = toArray (str _export);
private _chars = count _codes;
private _parts = (ceil (_chars / 900)) max 1;
// toFixed keeps large counts out of scientific notation, which the runner could not read.
format ["RWT EXPORT begin 1 %1", _chars toFixed 0] call _log;
for "_p" from 0 to (_parts - 1) do {
    ("RWT EXPORT line 1 " + str (_p + 1) + " " + toString (_codes select [_p * 900, 900])) call _log;
};
format ["RWT EXPORT end %1", _chars toFixed 0] call _log;

format ["RWT AUTO done at %1 s", round time] call _log;
sleep 2;
// On a server, everyone goes back to the mission list. A local test server (test-run.ps1 -Dedicated) shuts down.
call RWT_fnc_endRun;

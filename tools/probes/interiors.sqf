/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: groundwork for interior props (Civilian village homes and
    VC composition structures). No RW_2 code is tested; the probe measures SOG classes and buildings in game, because
    the SOG files are encrypted. Runs on Tien Giang: the Mo Cay maps' homes are the same SOG hut models.

    1. Structures: every hut model the Mo Cay and Tien Giang indexes call a home, and every structure the RWBM
       library compositions use. For each class: exists, model, boundingBoxReal, building positions (model space,
       roofed, the RW_fnc_caHomes indoor score), then a 0.5 m floor survey of the box: each cell's floor height,
       headroom, whether a roof covers it and how enclosed it is.
    2. Terrain huts on Tien Giang: per home model, how many there are, what typeOf gives, and which terrain or
       mission objects already stand inside the first three (the "no objects already there" question).
    3. Kit props: a shortlist of village and VC props, spawned one at a time for their box size.
    4. The prop listing: every public CfgVehicles class that is not a man, vehicle or weapon, from config only
       (class, model, editor category and subcategory, display name).
    Logs "RWT PROBE ..." lines, short enough for diag_log. Runs scheduled on the server; the mission ends when it
    returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _r2 = { (round (_this * 100)) / 100 };
private _v2 = { _this apply { (round (_x * 100)) / 100 } };

// Lines are chunked so diag_log never truncates them.
private _fnc_chunked = {
    params ["_prefix", "_items", ["_per", 30]];
    private _n = count _items;
    if (_n == 0) exitWith { format ["%1 none", _prefix] call _log };
    for "_i" from 0 to (_n - 1) step _per do {
        format ["%1 [%2-%3/%4] %5", _prefix, _i + 1, (_i + _per) min _n, _n, (_items select [_i, _per]) joinString " "] call _log;
    };
};

// A test place: flat, open and away from the base, so a spawned hut meets nothing.
private _place = [RWT_tp getPos [600, 90], 0, 800, 25, 0, 0.1, 0] call BIS_fnc_findSafePos;
if (count _place < 2) then { _place = RWT_tp getPos [600, 90] };
_place = [_place select 0, _place select 1, 0];
format ["test place %1, surface water %2", _place call _v2, surfaceIsWater _place] call _log;
{ _x hideObjectGlobal true } forEach (nearestTerrainObjects [_place, [], 40, false]);

// ---------------------------------------------------------------------------------------------------------------
// 1. Structures.
private _structures = [
    // Village homes (Tien Giang and Mo Cay indexes).
    "Land_vn_hut_01", "Land_vn_hut_02", "Land_vn_hut_03", "Land_vn_hut_04", "Land_vn_hut_05", "Land_vn_hut_06",
    "Land_vn_hut_07", "Land_vn_hut_08", "Land_vn_hut_mont_01", "Land_vn_hut_mont_02", "Land_vn_hut_mont_03",
    "Land_vn_hut_mont_04", "Land_vn_hut_mont_05", "Land_vn_hut_river_01", "Land_vn_hut_river_02",
    "Land_vn_hut_river_03", "Land_vn_pierwooden_01_hut_f",
    // Library composition structures.
    "Land_vn_o_shelter_01", "Land_vn_o_shelter_02", "Land_vn_o_shelter_03", "Land_vn_o_shelter_04",
    "Land_vn_o_shelter_05", "Land_vn_o_shelter_06", "Land_vn_o_platform_01", "Land_vn_o_platform_04",
    "Land_vn_o_platform_06", "Land_vn_o_bunker_01", "Land_vn_o_bunker_02", "Land_vn_o_bunker_03",
    "Land_vn_o_bunker_04", "Land_vn_o_tower_02", "Land_vn_shed_07_f", "Land_vn_slum_house01_f",
    "Land_vn_slum_house02_f", "Land_vn_slum_house03_f", "Land_Slum_01_F", "Land_Slum_02_F", "Land_Slum_House01_F",
    "Land_Slum_House02_F", "Land_Slum_House03_F", "Land_Shed_02_F", "Land_Shed_05_F", "Land_Shed_06_F",
    "Land_Shed_07_F", "Land_cargo_addon02_V1_F", "Land_vn_woodenshelter_01_f", "Land_vn_marketshelter_f",
    "Land_vn_nav_boathouse_pierl", "LAND_uns_vccache1", "LAND_uns_vccache1e", "LAND_uns_vcshelter6",
    "LAND_uns_villshelter2"
];

private _fnc_isMine = {
    params ["_row", "_building"];
    private _hit = _row select 2;
    private _parent = _row select 3;
    !isNull _building && {_hit == _building || {_parent == _building} || {!isNull _hit && {(objectParent _hit) == _building}}}
};

// The RW_fnc_caHomes score: from 1 m above, 8 rays out 8 m, how many hit this building.
private _fnc_enclosed = {
    params ["_floorASL", "_building", ["_up", 1]];
    private _from = _floorASL vectorAdd [0, 0, _up];
    private _hits = 0;
    for "_i" from 0 to 7 do {
        private _a = _i * 45;
        private _s = lineIntersectsSurfaces [_from, _from vectorAdd [8 * (sin _a), 8 * (cos _a), 0], objNull, objNull, true, 1, "GEOM", "NONE"];
        if (_s isNotEqualTo [] && {[_s select 0, _building] call _fnc_isMine}) then { _hits = _hits + 1 };
    };
    _hits
};

{
    private _class = _x;
    private _cfg = configFile >> "CfgVehicles" >> _class;
    if (!isClass _cfg) then {
        format ["struct %1: exists false", _class] call _log;
        continue;
    };
    private _b = createVehicle [_class, _place, [], 0, "CAN_COLLIDE"];
    _b setDir 0;
    _b setPosATL _place;
    _b enableSimulationGlobal false;
    sleep 1;

    private _info = getModelInfo _b;
    private _bb = boundingBoxReal _b;
    private _positions = _b buildingPos -1;
    format ["struct %1: exists true, typeOf %2, model %3, kind house %4, bbMin %5, bbMax %6, positions %7, mapSize %8",
        _class, typeOf _b, _info select 1, _b isKindOf "House", (_bb select 0) call _v2, (_bb select 1) call _v2,
        count _positions, getNumber (_cfg >> "mapSize")] call _log;

    // Building positions in model space with roof (the caHomes 0.4-12 m test) and enclosure score.
    private _posItems = _positions apply {
        private _asl = AGLtoASL _x;
        private _roof = lineIntersects [_asl vectorAdd [0, 0, 0.4], _asl vectorAdd [0, 0, 12]];
        private _m = (_b worldToModel _x) call _v2;
        format ["%1/%2/%3:r%4e%5", _m select 0, _m select 1, _m select 2, [0, 1] select _roof, [_asl, _b] call _fnc_enclosed]
    };
    [format ["struct %1 bpos", _class], _posItems, 12] call _fnc_chunked;

    // Floor survey: 0.5 m cells inside the box, 0.25 m in from its edge. For each cell every surface on a line down
    // through the box; an upward-facing one (this building's, or the ground) with at least 1.2 m clear above it is a
    // floor. Kept: floors with a roof of this building above. Cell text x/y/zModel:h(headroom)e(enclosure).
    (_bb select 0) params ["_x0", "_y0", "_z0"];
    (_bb select 1) params ["_x1", "_y1", "_z1"];
    private _cells = [];
    private _open = 0;
    private _baseASL = getPosASL _b;
    for "_cx" from (_x0 + 0.25) to (_x1 - 0.25) step 0.5 do {
        for "_cy" from (_y0 + 0.25) to (_y1 - 0.25) step 0.5 do {
            private _top = AGLtoASL (_b modelToWorld [_cx, _cy, _z1 + 0.5]);
            private _bottom = AGLtoASL (_b modelToWorld [_cx, _cy, _z0 - 0.5]);
            private _hits = lineIntersectsSurfaces [_top, _bottom, objNull, objNull, true, -1, "GEOM", "NONE", false];
            // The ground under the cell, in case the line stops short of it.
            if (_hits findIf { isNull (_x select 2) } == -1) then {
                private _g = [_top select 0, _top select 1, getTerrainHeightASL [_top select 0, _top select 1]];
                _hits pushBack [_g, [0, 0, 1], objNull, objNull];
            };
            private _found = false;
            {
                private _row = _x;
                private _isGround = isNull (_row select 2);
                private _normal = _row select 1;
                if ((_normal select 2) > 0.7 && {_isGround || {[_row, _b] call _fnc_isMine}}) then {
                    private _floor = _row select 0;
                    private _up = lineIntersectsSurfaces [_floor vectorAdd [0, 0, 0.05], _floor vectorAdd [0, 0, 12], objNull, objNull, true, 1, "GEOM", "NONE"];
                    private _head = if (_up isEqualTo []) then { 99 } else { ((_up select 0) select 0) distance _floor };
                    private _roofMine = _up isNotEqualTo [] && {[_up select 0, _b] call _fnc_isMine};
                    if (_head >= 1.2 && {_roofMine}) then {
                        private _m = (_b worldToModel ASLtoAGL _floor) call _v2;
                        _cells pushBack format ["%1/%2/%3:h%4e%5", _m select 0, _m select 1, _m select 2, _head call _r2, [_floor, _b] call _fnc_enclosed];
                        _found = true;
                    };
                    if (_head >= 1.2 && {!_roofMine}) then { _open = _open + 1 };
                };
                if (_found) exitWith {};
            } forEach _hits;
        };
    };
    format ["struct %1 floor: roofed cells %2 (%3 m2), open floor cells %4", _class, count _cells, (count _cells) * 0.25, _open] call _log;
    [format ["struct %1 cells", _class], _cells, 14] call _fnc_chunked;

    deleteVehicle _b;
    sleep 0.2;
} forEach _structures;

// ---------------------------------------------------------------------------------------------------------------
// 2. Terrain huts on Tien Giang.
private _homeModels = [
    "vn_hut_01.p3d", "vn_hut_02.p3d", "vn_hut_03.p3d", "vn_hut_04.p3d", "vn_hut_05.p3d", "vn_hut_06.p3d",
    "vn_hut_07.p3d", "vn_hut_08.p3d", "vn_hut_mont_01.p3d", "vn_hut_mont_02.p3d", "vn_hut_mont_03.p3d",
    "vn_hut_mont_04.p3d", "vn_hut_mont_05.p3d", "vn_hut_river_01.p3d", "vn_hut_river_02.p3d", "vn_hut_river_03.p3d"
];
private _ws = worldSize;
private _all = nearestTerrainObjects [[_ws / 2, _ws / 2, 0], ["HOUSE", "BUILDING"], _ws * 0.75, false, true];
format ["terrain %1: %2 house/building/hut objects", worldName, count _all] call _log;
{
    private _model = _x;
    private _list = _all select { (toLower ((getModelInfo _x) select 0)) isEqualTo _model };
    private _types = [];
    { _types pushBackUnique typeOf _x } forEach _list;
    format ["terrain %1: count %2, typeOf %3", _model, count _list, _types] call _log;
    {
        private _h = _x;
        private _bb = boundingBoxReal _h;
        (_bb select 0) params ["_x0", "_y0"];
        (_bb select 1) params ["_x1", "_y1"];
        private _near = nearestObjects [_h, [], 15];
        { _near pushBackUnique _x } forEach (nearestTerrainObjects [_h, [], 15, false]);
        private _inside = _near select {
            _x != _h && {
                private _m = _h worldToModel (getPosATL _x);
                (_m select 0) > _x0 && {(_m select 0) < _x1} && {(_m select 1) > _y0} && {(_m select 1) < _y1}
            }
        };
        private _names = _inside apply {
            private _t = typeOf _x;
            private _m = (_h worldToModel (getPosATL _x)) call _v2;
            format ["%1@%2/%3", [_t, (getModelInfo _x) select 0] select (_t isEqualTo ""), _m select 0, _m select 1]
        };
        [format ["terrain %1 #%2 at %3 dir %4 inside", _model, _forEachIndex + 1, (getPosATL _h) call _v2, round getDir _h], _names, 10] call _fnc_chunked;
    } forEach (_list select [0, 3]);
} forEach _homeModels;

// ---------------------------------------------------------------------------------------------------------------
// 3. Kit prop shortlist.
private _props = [
    // Village household.
    "mat_hay", "uns_mat1", "uns_mat2", "uns_mat3", "uns_mat4", "Land_vn_bedrag_01", "vn_o_item_bedroll_01",
    "Land_vn_wicker_basket_ep1", "Land_vn_basket_ep1", "Land_Basket_F", "Land_vn_sack_f", "Land_vn_sacks_goods_f",
    "Land_vn_sacks_heap_f", "Land_vn_foodsacks_01_small_brown_f", "Land_vn_foodsacks_01_large_brown_f",
    "Land_vn_foodsack_01_full_brown_f", "vn_prop_food_sack_02_gh", "vn_prop_food_sack_01_gh", "Land_vn_c_prop_pot_01",
    "Land_vn_c_prop_pot_02", "Land_vn_c_prop_pot_03", "Land_vn_vase_loam_ep1", "Land_vn_vase_loam_2_ep1",
    "Land_vn_vase_loam_3_ep1", "Land_vn_stand_water_ep1", "Land_vn_candle_01", "Land_vn_stul_kuch1", "Land_vn_bench_f",
    "Land_vn_fireplace_f", "vn_prop_drink_04_gh", "Land_vn_woodencrate_01_f", "Land_vn_bucket_f", "Land_vn_barrelwater_f",
    "Land_vn_tableplastic_01_f", "Land_vn_woodentable_small_f", "Land_vn_chairwood_f", "Land_vn_canisterplastic_f",
    // VC supply.
    "vn_o_ammobox_06", "vn_o_ammobox_full_06", "vn_o_ammobox_full_10", "Land_vn_pavn_weapons_stack1",
    "Land_vn_pavn_weapons_stack2", "Land_vn_pavn_weapons_stack3", "Land_vn_pavn_weapons_cache", "Land_vn_pavn_can",
    "Land_vn_pavn_30_can", "Land_vn_woodencrate_01_stack_x3_f", "Land_vn_woodencrate_01_stack_x5_f",
    "vn_o_item_canteen_01", "vn_o_item_shovel_01", "vn_o_item_shovel_02", "vn_o_item_map_case_01",
    "vn_o_item_firstaid_01", "vn_o_item_machete_02", "vn_o_prop_r311_01", "vn_o_prop_t884_01", "vn_o_prop_t102e_01",
    "vn_o_pack_01", "vn_o_pack_02"
];
{
    private _class = _x;
    if (!isClass (configFile >> "CfgVehicles" >> _class)) then {
        format ["prop %1: exists false", _class] call _log;
        continue;
    };
    private _o = createVehicle [_class, _place, [], 0, "CAN_COLLIDE"];
    _o enableSimulationGlobal false;
    _o setPosATL _place;
    sleep 0.1;
    private _bb = boundingBoxReal _o;
    private _size = (_bb select 1) vectorDiff (_bb select 0);
    format ["prop %1: exists true, size %2, bbMinZ %3, model %4, scope %5",
        _class, _size call _v2, ((_bb select 0) select 2) call _r2, (getModelInfo _o) select 1,
        getNumber (configFile >> "CfgVehicles" >> _class >> "scope")] call _log;
    deleteVehicle _o;
} forEach _props;

// ---------------------------------------------------------------------------------------------------------------
// 4. Prop listing from config.
private _listed = "getNumber (_x >> 'scope') == 2" configClasses (configFile >> "CfgVehicles");
private _count = 0;
{
    private _c = configName _x;
    if (_c isKindOf "AllVehicles" || {_c isKindOf "CAManBase"} || {_c isKindOf "WeaponHolder"} || {_c isKindOf "Logic"}) then { continue };
    private _model = getText (_x >> "model");
    if (_model isEqualTo "" || {_model find "\empty" >= 0}) then { continue };
    _count = _count + 1;
    format ["list %1 | %2 | %3 | %4 | %5", _c, _model, getText (_x >> "editorCategory"), getText (_x >> "editorSubcategory"), getText (_x >> "displayName")] call _log;
} forEach _listed;
format ["list done: %1 classes", _count] call _log;

{ _x hideObjectGlobal false } forEach (nearestTerrainObjects [_place, [], 40, false]);
"done" call _log;

/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the Remains module (RW_Core_Remains). RW_Test places one
    (for the die and bag import directives); the probe starts its own only when it is missing, and turns Debug on
    either way. It uses RW_Test's Home Base (RWT_HB_Eden) and its BASE respawn. Every ACE action (body bag, drag, drop) is called on the test player's own machine, as the
    ACE menu would. Lines are "RWT PROBE PASS|FAIL|INFO <case> : <detail>".

    A. The module is ready and the remains result is there, both lists empty.
    B. A real death in the field: one body row with the unit's class and face as the client sees them, his rifle in
       the loadout, at the death spot. After the respawn the old body is still there and not in the garbage
       collector. The server RPT's "RW Remains: recorded" line says whether the rifle came from the death read or
       from the gear noted before death (open question).
    C. ACE body bag on that body (from the client): the row becomes a bag with the same id and loadout. ACE then
       deletes the corpse, and nothing is listed as gone.
    D. The bag is loaded as ACE cargo into a truck: its position follows the truck. The truck drives into the Home
       Base's exclusion area: the bag is recovered there, with the base's id, and no longer tracked.
    E. A second death. The test player drags the body (ACE drag makes a clone and hides the corpse 10 m down): the
       row's position follows him. After the drop the body lies where he left it, still tracked.
    F. Next session, simulated: the export's rows plus one made-up blue bag go back through RW_fnc_rmParseSettings
       and RW_fnc_rmRestore. The body comes back dead, same class, face (read on the client) and id; the bag comes
       back as its class at its spot. The next export gives the same rows. The restored body can be bagged with ACE.
    G. A body ACE deletes after its player left (the disconnect is simulated: the swap mark is set and the body
       deleted) is laid back under the same id, not listed as gone.
    H. A tracked bag deleted by anything else is listed as gone.
    I. A death inside the Home Base's exclusion area is not recorded.
    Not covered: a real disconnect (one client), a player who joins later seeing the restored face, a body in water.
    Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _pass = 0;
private _fail = 0;
private _fnc_check = {
    params ["_case", "_ok", "_detail"];
    if (_ok) then { _pass = _pass + 1 } else { _fail = _fail + 1 };
    format ["%1 %2 : %3", ["FAIL", "PASS"] select _ok, _case, _detail] call _log;
};

// Runs _code on the test player's machine with _args and returns its value (never nil), or "NO REPLY".
private _fnc_client = {
    params ["_args", "_code", ["_timeout", 15]];
    missionNamespace setVariable ["RWP_reply", nil];
    [[_args, _code], {
        params ["_args", "_code"];
        private _r = _args call _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r], { missionNamespace setVariable ["RWP_reply", _this select 0] }] remoteExec ["call", 2];
    }] remoteExec ["spawn", RWT_tp];
    private _t = time;
    waitUntil { sleep 0.25; !isNil { missionNamespace getVariable "RWP_reply" } || {time - _t > _timeout} };
    missionNamespace getVariable ["RWP_reply", "NO REPLY"]
};

private _fnc_god = {
    params ["_on"];
    [RWT_tp, !_on] remoteExec ["allowDamage", RWT_tp];
    [RWT_tp, _on] remoteExec ["setCaptive", RWT_tp];
    RWT_tp setVariable ["RWT_god", _on, true];
    RWT_tp setVariable ["ace_medical_allowDamage", !_on, true];
};

private _fnc_result = {
    private _map = [(missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["remains", []]] call RW_fnc_pairsToHashMap;
    if (isNil "_map") then { _map = createHashMap };
    _map
};

private _fnc_entry = {
    params ["_id"];
    private _i = RW_rm_tracked findIf { (_x get "id") isEqualTo _id };
    if (_i < 0) exitWith { createHashMap };
    RW_rm_tracked select _i
};

private _fnc_removedRow = {
    params ["_id"];
    private _i = RW_rm_removed findIf { (_x select 0) isEqualTo _id };
    if (_i < 0) exitWith { createHashMap };
    [(RW_rm_removed select _i) select 1] call RW_fnc_pairsToHashMap
};

private _fnc_moveTp = {
    params ["_pos"];
    [RWT_tp, _pos] remoteExec ["setPosATL", RWT_tp];
    sleep 2;
};

// Kills the test player where he stands and waits for his respawn. Returns the old body.
private _uid = getPlayerUID RWT_tp;
private _fnc_die = {
    private _old = RWT_tp;
    [false] call _fnc_god;
    sleep 1;
    RWT_tp setDamage 1;
    private _t = time;
    waitUntil { sleep 0.5; !alive _old || {time - _t > 10} };
    _t = time;
    waitUntil {
        sleep 1;
        private _new = allPlayers select { alive _x && {_x != _old} && {getPlayerUID _x == _uid} };
        if (_new isNotEqualTo []) then { RWT_tp = _new # 0 };
        RWT_tp != _old || {time - _t > 60}
    };
    publicVariable "RWT_tp";
    [true] call _fnc_god;
    sleep 3;
    _old
};

// ---- Setup: the Home Base and a dry field spot 300 m outside its exclusion area.
private _t = time;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_hb_areas", []]) isNotEqualTo [] || {time - _t > 60} };
if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) exitWith { "FAIL setup : no Home Base in the mission" call _log };
(RW_hb_areas select 0) params ["_hbId", "_hbPos", "", "_hbRadius"];
private _field = [];
{
    private _try = _hbPos getPos [_hbRadius + 300, _x];
    if (!surfaceIsWater _try && {_field isEqualTo []}) then { _field = [_try select 0, _try select 1, 0] };
} forEach [90, 180, 270, 0, 45, 135, 225, 315];
format ["INFO setup : Home Base %1 at %2, exclusion %3 m; field spot %4", _hbId, _hbPos, _hbRadius, _field] call _log;

// ---- A. Start the module.
// RW_Test now has a Remains module placed (for the die and bag import directives). The probe starts its own only
// when that one isn't there, and turns debug on either way, so the "RW Remains:" lines are in the server's RPT.
if !(missionNamespace getVariable ["RW_rm_active", false]) then {
    private _logic = (createGroup [sideLogic, true]) createUnit ["Logic", [0, 0, 0], [], 0, "NONE"];
    _logic setVariable ["Debug", true];
    [_logic, [], true] spawn RW_fnc_moduleRemains;
};
_t = time;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_rm_ready", false]) || {time - _t > 60} };
RW_rm_debug = true;
private _res = [] call _fnc_result;
["A ready", missionNamespace getVariable ["RW_rm_ready", false], "RW_rm_ready"] call _fnc_check;
["A result", (_res getOrDefault ["type", ""]) isEqualTo "remains" && {(_res getOrDefault ["remains", -1]) isEqualTo []} && {(_res getOrDefault ["removed", -1]) isEqualTo []},
    format ["%1", (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["remains", "none"]]] call _fnc_check;

// ---- B. A death in the field.
[_field] call _fnc_moveTp;
sleep 3;
private _seen = [[RWT_tp], { params ["_u"]; [face _u, primaryWeapon _u, typeOf _u] }] call _fnc_client;
_seen params [["_clientFace", ""], ["_rifle", ""], ["_class", ""]];
format ["INFO B : client sees face '%1', rifle '%2', class %3", _clientFace, _rifle, _class] call _log;
private _body = call _fnc_die;
private _entry = if (RW_rm_tracked isEqualTo []) then { createHashMap } else { RW_rm_tracked select 0 };
private _id = _entry getOrDefault ["id", ""];
["B recorded", count RW_rm_tracked == 1 && {(_entry getOrDefault ["kind", ""]) isEqualTo "body"}, format ["tracked %1, id '%2'", count RW_rm_tracked, _id]] call _fnc_check;
["B class", (_entry getOrDefault ["class", ""]) isEqualTo _class && {(_entry getOrDefault ["unitClass", ""]) isEqualTo _class}, format ["%1", _entry getOrDefault ["class", ""]]] call _fnc_check;
["B face", (_entry getOrDefault ["face", ""]) isEqualTo _clientFace, format ["recorded '%1', client '%2'", _entry getOrDefault ["face", ""], _clientFace]] call _fnc_check;
private _recRifle = ((_entry getOrDefault ["loadout", []]) param [0, []]) param [0, ""];
["B rifle", _rifle isEqualTo "" || {_recRifle isEqualTo _rifle}, format ["recorded '%1', had '%2'", _recRifle, _rifle]] call _fnc_check;
["B position", ((_entry getOrDefault ["pos", [0, 0, 0]]) distance2D _field) < 5, format ["%1", _entry getOrDefault ["pos", []]]] call _fnc_check;
sleep 8;
["B body kept", !isNull _body && {!alive _body}, format ["old body %1", _body]] call _fnc_check;
["B not collected", !isNull _body && {!isInRemainsCollector _body}, format ["isInRemainsCollector %1", if (isNull _body) then { "null" } else { isInRemainsCollector _body }]] call _fnc_check;
["B export row", count ((([] call _fnc_result) getOrDefault ["remains", []])) == 1, "one row in the result"] call _fnc_check;

// ---- C. ACE body bag from the client.
[getPosATL _body vectorAdd [1, 0, 0]] call _fnc_moveTp;
private _loadoutB = +(_entry getOrDefault ["loadout", []]);
[[RWT_tp, _body], { params ["_u", "_b"]; [[_u, _b], "ACE_bodyBagObject"] call ace_medical_treatment_fnc_placeInBodyBagOrGrave; true }] call _fnc_client;
sleep 5;
_entry = [_id] call _fnc_entry;
private _bag = _entry getOrDefault ["obj", objNull];
["C bag", (_entry getOrDefault ["kind", ""]) isEqualTo "bag" && {!isNull _bag} && {_bag isKindOf "ACE_bodyBagObject"},
    format ["kind '%1', obj %2", _entry getOrDefault ["kind", ""], typeOf _bag]] call _fnc_check;
["C same record", (_entry getOrDefault ["loadout", []]) isEqualTo _loadoutB && {(_entry getOrDefault ["unitClass", ""]) isEqualTo _class} && {(_bag getVariable ["RW_rm_id", ""]) isEqualTo _id},
    format ["id on bag '%1'", _bag getVariable ["RW_rm_id", ""]]] call _fnc_check;
sleep 15;
format ["INFO C : old corpse is %1 now", ["still there", "deleted"] select isNull _body] call _log;
["C not gone", RW_rm_removed isEqualTo [] && {count RW_rm_tracked == 1}, format ["removed %1, tracked %2", count RW_rm_removed, count RW_rm_tracked]] call _fnc_check;

// ---- D. Cargo, then recovery at the Home Base.
private _truck = createVehicle ["B_Truck_01_transport_F", _field vectorAdd [15, 0, 0], [], 0, "NONE"];
sleep 2;
private _loaded = [_bag, _truck, true] call ace_cargo_fnc_loadItem;
sleep 1;
["D loaded", _loaded && {attachedTo _bag isEqualTo _truck}, format ["loadItem %1, attachedTo %2", _loaded, attachedTo _bag]] call _fnc_check;
_truck setPosATL (_field vectorAdd [80, 0, 0]);
sleep 5;
_entry = [_id] call _fnc_entry;
["D follows truck", ((_entry getOrDefault ["pos", [0, 0, 0]]) distance2D _truck) < 3, format ["row %1, truck %2", _entry getOrDefault ["pos", []], getPosATL _truck]] call _fnc_check;
_truck setPosATL (_hbPos vectorAdd [3, 3, 0]);
sleep 5;
private _removed = [_id] call _fnc_removedRow;
["D recovered", (_removed getOrDefault ["how", ""]) isEqualTo "recovered" && {(_removed getOrDefault ["base", ""]) isEqualTo _hbId} && {count ([_id] call _fnc_entry) == 0},
    format ["how '%1', base '%2'", _removed getOrDefault ["how", ""], _removed getOrDefault ["base", ""]]] call _fnc_check;
["D removed row", (_removed getOrDefault ["kind", ""]) isEqualTo "bag" && {(_removed getOrDefault ["date", ""]) isNotEqualTo ""} && {(_removed getOrDefault ["loadout", []]) isEqualTo _loadoutB},
    format ["%1", (RW_rm_removed param [0, ["", []]]) select 1 apply { _x select 0 }]] call _fnc_check;

// ---- E. A second death, then a drag.
private _field2 = _field vectorAdd [0, 40, 0];
[_field2] call _fnc_moveTp;
sleep 3;
private _body2 = call _fnc_die;
private _id2 = (RW_rm_tracked param [0, createHashMap]) getOrDefault ["id", ""];
["E recorded", count RW_rm_tracked == 1 && {_id2 isNotEqualTo _id}, format ["id '%1'", _id2]] call _fnc_check;
[getPosATL _body2 vectorAdd [1, 0, 0]] call _fnc_moveTp;
[[RWT_tp, _body2], { params ["_u", "_b"]; [_u, _b] call ace_dragging_fnc_startDrag; true }] call _fnc_client;
sleep 4;
private _clones = (entities [["ace_dragging_clone"], [], true, false]) select { ((_x getVariable ["ace_dragging_original", []]) param [0, objNull]) isEqualTo _body2 };
["E clone", _clones isNotEqualTo [] && {isObjectHidden _body2}, format ["clones %1, body hidden %2, body z %3", count _clones, isObjectHidden _body2, (getPosATL _body2) select 2]] call _fnc_check;
[[RWT_tp], { params ["_u"]; _u setPosATL ((getPosATL _u) vectorAdd [25, 0, 0]); true }] call _fnc_client;
sleep 5;
_entry = [_id2] call _fnc_entry;
["E follows dragger", ((_entry getOrDefault ["pos", [0, 0, 0]]) distance2D RWT_tp) < 4, format ["row %1, player %2", _entry getOrDefault ["pos", []], getPosATL RWT_tp]] call _fnc_check;
[[RWT_tp], { params ["_u"]; [_u, _u getVariable ["ace_dragging_draggedObject", objNull]] call ace_dragging_fnc_dropObject; true }] call _fnc_client;
sleep 5;
_entry = [_id2] call _fnc_entry;
["E dropped", !isNull _body2 && {!isObjectHidden _body2} && {(_entry getOrDefault ["obj", objNull]) isEqualTo _body2} && {((_entry getOrDefault ["pos", [0, 0, 0]]) distance2D _body2) < 2}
    && {(_body2 distance2D _field2) > 15},
    format ["body at %1, row %2", getPosATL _body2, _entry getOrDefault ["pos", []]]] call _fnc_check;

// ---- F. Next session, simulated.
[true] call RW_fnc_rmTick;
private _rows = +(([] call _fnc_result) getOrDefault ["remains", []]);
private _bodyRow = [_rows param [0, []]] call RW_fnc_pairsToHashMap;
if (isNil "_bodyRow") then { _bodyRow = createHashMap };
private _bagPos = _field vectorAdd [0, -30, 0];
_rows pushBack [
    ["id", "RMP-bag"], ["kind", "bag"], ["class", "ACE_bodyBagObject_blue"], ["unitClass", _class],
    ["loadout", _bodyRow getOrDefault ["loadout", []]], ["face", _bodyRow getOrDefault ["face", ""]],
    ["pos", _bagPos], ["dir", 45], ["diedDate", "1968-03-14"], ["diedTime", "14:32"]
];
isNil {
    RW_rm_tracked = [];
    RW_rm_removed = [];
    deleteVehicle _body2;
};
sleep 1;
private _parsed = ([createHashMapFromArray [["remains", _rows]]] call RW_fnc_rmParseSettings) get "remains";
{ [_x] call RW_fnc_rmRestore } forEach _parsed;
sleep 3;
private _rBody = ([_id2] call _fnc_entry) getOrDefault ["obj", objNull];
private _rBag = (["RMP-bag"] call _fnc_entry) getOrDefault ["obj", objNull];
["F body back", !isNull _rBody && {!alive _rBody} && {typeOf _rBody isEqualTo (_bodyRow getOrDefault ["unitClass", "?"])} && {(_rBody getVariable ["RW_rm_id", ""]) isEqualTo _id2},
    format ["%1, alive %2", typeOf _rBody, alive _rBody]] call _fnc_check;
["F body place", ((getPosATL _rBody) distance2D (_bodyRow getOrDefault ["pos", [0, 0, 0]])) < 2, format ["at %1, row %2", getPosATL _rBody, _bodyRow getOrDefault ["pos", []]]] call _fnc_check;
private _rSeen = [[_rBody], { params ["_b"]; [face _b, uniform _b, vest _b, headgear _b] }] call _fnc_client;
_rSeen params [["_rFace", ""], ["_rUniform", ""], ["_rVest", ""], ["_rHeadgear", ""]];
["F face on client", _rFace isEqualTo (_bodyRow getOrDefault ["face", "?"]), format ["client '%1', row '%2'", _rFace, _bodyRow getOrDefault ["face", ""]]] call _fnc_check;
private _rowLoadout = _bodyRow getOrDefault ["loadout", []];
private _rowGear = [(_rowLoadout param [3, []]) param [0, ""], (_rowLoadout param [4, []]) param [0, ""], _rowLoadout param [6, ""]];
["F gear on client", [_rUniform, _rVest, _rHeadgear] isEqualTo _rowGear, format ["client %1, row %2", [_rUniform, _rVest, _rHeadgear], _rowGear]] call _fnc_check;
private _rRifle = ((_bodyRow getOrDefault ["loadout", []]) param [0, []]) param [0, ""];
private _holders = (nearestObjects [_rBody, ["WeaponHolderSimulated", "GroundWeaponHolder"], 5]) select { _rRifle in (weaponCargo _x) };
format ["INFO F : restored body's rifle '%1' %2", _rRifle,
    if (primaryWeapon _rBody isEqualTo _rRifle) then { "is in his hands" } else { ["is nowhere near", "lies beside him"] select (_holders isNotEqualTo []) }] call _log;
["F not collected", !isNull _rBody && {!isInRemainsCollector _rBody}, "restored body kept from the collector"] call _fnc_check;
["F bag back", !isNull _rBag && {typeOf _rBag isEqualTo "ACE_bodyBagObject_blue"} && {(_rBag distance2D _bagPos) < 1}, format ["%1 at %2", typeOf _rBag, getPosATL _rBag]] call _fnc_check;
[true] call RW_fnc_rmTick;
private _again = ([] call _fnc_result) getOrDefault ["remains", []];
private _againBody = [_again select { ((_x select 0) select 1) isEqualTo _id2 } param [0, []]] call RW_fnc_pairsToHashMap;
if (isNil "_againBody") then { _againBody = createHashMap };
["F same rows", count _again == 2 && {(_againBody getOrDefault ["loadout", 0]) isEqualTo (_bodyRow getOrDefault ["loadout", 1])} && {(_againBody getOrDefault ["diedDate", 0]) isEqualTo (_bodyRow getOrDefault ["diedDate", 1])}
    && {((_againBody getOrDefault ["pos", [0, 0, 0]]) distance2D (_bodyRow getOrDefault ["pos", [9, 9, 9]])) < 2},
    format ["rows %1", count _again]] call _fnc_check;
[getPosATL _rBody vectorAdd [1, 0, 0]] call _fnc_moveTp;
[[RWT_tp, _rBody], { params ["_u", "_b"]; [[_u, _b], "ACE_bodyBagObject"] call ace_medical_treatment_fnc_placeInBodyBagOrGrave; true }] call _fnc_client;
sleep 5;
_entry = [_id2] call _fnc_entry;
["F restored body bagged", (_entry getOrDefault ["kind", ""]) isEqualTo "bag" && {!isNull (_entry getOrDefault ["obj", objNull])}, format ["kind '%1'", _entry getOrDefault ["kind", ""]]] call _fnc_check;

// ---- G. Body deleted after its player left: laid back.
private _swapRow = +_bodyRow;
_swapRow set ["id", "RMP-swap"];
_swapRow set ["pos", _field vectorAdd [0, -50, 0]];
[_swapRow] call RW_fnc_rmRestore;
sleep 2;
_entry = ["RMP-swap"] call _fnc_entry;
private _swapOld = _entry getOrDefault ["obj", objNull];
_entry set ["swap", time];
deleteVehicle _swapOld;
sleep 5;
_entry = ["RMP-swap"] call _fnc_entry;
private _swapNew = _entry getOrDefault ["obj", objNull];
["G laid back", !isNull _swapNew && {_swapNew isNotEqualTo _swapOld} && {!alive _swapNew} && {count (["RMP-swap"] call _fnc_removedRow) == 0},
    format ["new body %1", _swapNew]] call _fnc_check;

// ---- H. A bag deleted by anything else is gone.
deleteVehicle _rBag;
sleep 5;
private _goneRow = ["RMP-bag"] call _fnc_removedRow;
["H gone", (_goneRow getOrDefault ["how", ""]) isEqualTo "gone" && {count (["RMP-bag"] call _fnc_entry) == 0}, format ["how '%1'", _goneRow getOrDefault ["how", ""]]] call _fnc_check;

// ---- I. A death inside the Home Base is not recorded.
private _before = count RW_rm_tracked;
[_hbPos vectorAdd [4, -4, 0]] call _fnc_moveTp;
sleep 3;
call _fnc_die;
["I not recorded", count RW_rm_tracked == _before, format ["tracked %1 before, %2 after", _before, count RW_rm_tracked]] call _fnc_check;

private _final = [] call _fnc_result;
format ["INFO end : remains %1, removed %2", count (_final getOrDefault ["remains", []]), count (_final getOrDefault ["removed", []])] call _log;
format ["summary: %1 pass, %2 fail", _pass, _fail] call _log;

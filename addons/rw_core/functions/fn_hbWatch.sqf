/*
    Home Base watchdog, every 10 seconds on the server (started by the first RW_fnc_hbCreate). Our AI keep out of
    every base's exclusion area: a living unit spawned by an RW system (tagged RW_from) found inside one is ordered
    straight out to 50 m past the edge (RW_fnc_hbEdge), at most every 30 seconds per unit. Routes and destinations
    already avoid bases; this catches what the engine or LAMBS does in contact, a path cut across a base, or a
    wanderer, and sends them back out once the fight lets them go.

    Left alone: players; Mounted QRF, Reinforcements and AI Crew, which may follow players in; anyone handcuffed or
    surrendering (a prisoner, HVT or downed pilot brought in), anyone in a player's group, and anyone in a vehicle
    a player drives (its driver is a player, so it is not ours). A vehicle is handled through its driver.
*/
if (!isServer) exitWith {};

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
if (_areas isEqualTo []) exitWith {};

private _ids = missionNamespace getVariable ["RW_core_ids", createHashMap];
private _exempt = ["Mounted QRF", "Reinforcements", "AI Crew"];

{
    _x params ["_baseId", "_centre", "", "_radius"];
    if (_radius <= 0) then { continue };
    private _sent = [];
    {
        // A man on foot, or the driver of a vehicle (crew inside a vehicle are not listed on their own).
        private _unit = if (_x isKindOf "CAManBase") then { _x } else { driver _x };
        if (isNull _unit || {!alive _unit}) then { continue };
        private _from = _unit getVariable ["RW_from", ""];
        if (_from isEqualTo "") then { continue };
        if (isPlayer _unit || {(_ids getOrDefault [_from, ""]) in _exempt}) then { continue };
        if (_unit getVariable ["ace_captives_isHandcuffed", false] || {_unit getVariable ["ace_captives_isSurrendering", false]}) then { continue };
        if (isPlayer leader group _unit) then { continue };
        if (time - (_unit getVariable ["RW_hb_sentAt", -1e9]) < 30) then { continue };

        _unit setVariable ["RW_hb_sentAt", time];
        _unit doMove ([getPosATL _unit, 50] call RW_fnc_hbEdge);
        _sent pushBackUnique _from;
    } forEach (_centre nearEntities [["CAManBase", "LandVehicle", "Ship"], _radius]);
    if (_sent isNotEqualTo []) then {
        diag_log format ["RW Home Base '%1': sent units of %2 back out of the exclusion area.", _baseId, _sent];
    };
} forEach _areas;

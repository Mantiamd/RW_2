/*
    Records one death or destruction done from an aircraft under the fixed result "air". Called with the
    EntityKilled arguments [victim, killer, instigator] by the mission handler RW_fnc_tagFrom adds, and by the Killed
    handlers of the Destroy, Destroy Comms and POO Site targets, because a building-type target may not raise
    EntityKilled. A victim is counted once either way.

    The victim must carry an RW_from tag (RW_fnc_tagFrom), so Eden units and terrain buildings are left out. Then
    the kill is from the air when either:
      - the shooter is alive and inside a live aircraft, and on the side of a player. A crash onto a target is not
        a strike, and an enemy aircraft's own losses are not credited to player pilots. Credit goes to the group of
        the aircraft's commander, or of the shooter;
      - RETRO Fire Support credits the round to the observer who called it (Arc Light, Daisy Cutter, gunship): the
        shooter is the caller of one of its open strikes (RETROCFF_CAS_STRIKES, RetroCFF_fnc_casStrikeZone), or
        no shooter but the victim himself (those bombs set none in single player), and the victim is inside that strike's
        area. Credit goes to the caller's group, and the aircraft is the strike's ("" when its class isn't loaded).
        The caller's own fire into the area while the strike is open would count too; callers stand well off.
    Men are counted per instruction with the crediting group callsigns. A vehicle, gun or object gets a row of its
    own. Callsigns only, never player names or UIDs.
    Each system's own counts are unchanged: air only says which of their losses came from the air. Server only.
*/
params [["_victim", objNull, [objNull]], ["_killer", objNull, [objNull]], ["_instigator", objNull, [objNull]]];

if (!isServer || {isNil "RW_air_men"} || {isNull _victim}) exitWith {};
if (_victim getVariable ["RW_air_counted", false]) exitWith {};

private _from = _victim getVariable ["RW_from", ""];
if (_from isEqualTo "") exitWith {};

// The instigator is the gunner or pilot when a vehicle does the killing.
private _shooter = [_instigator, _killer] select (isNull _instigator);
// ACE medical can kill a wounded man later with no killer of its own, so the last hit he took stands in.
if (isNull _shooter || {_shooter isEqualTo _victim}) then {
    _shooter = _victim getVariable ["ace_medical_lastInstigator", objNull];
    if (isNull _shooter) then { _shooter = _victim getVariable ["ace_medical_lastDamageSource", objNull] };
};
// ACE's last damage is often a fall or a knock with no shooter after the bomb that put him down: the last aircraft
// that wounded him stands in (RW_fnc_airHits), if it was within the last 10 minutes.
private _hit = _victim getVariable ["RW_air_hit", []];
if ((isNull _shooter || {_shooter isEqualTo _victim}) && {_hit isNotEqualTo []} && {serverTime - (_hit param [1, 0]) < 600}) then {
    _shooter = _hit param [0, objNull];
};
// A man an ACE frag fragment killed outright, with no shooter at all: the burst near him in the last 5 s
// (RW_fnc_airHits), the newest first, stands in.
if ((isNull _shooter || {_shooter isEqualTo _victim}) && {(missionNamespace getVariable ["RW_air_blasts", []]) isNotEqualTo []}) then {
    private _pos = getPosASL _victim;
    private _recent = +RW_air_blasts;
    reverse _recent;
    private _at = _recent findIf { serverTime - (_x select 1) < 5 && {(_pos distance (_x select 0)) <= (_x select 3)} };
    if (_at != -1) then { _shooter = (_recent select _at) select 2 };
};
private _aircraftClass = "";
private _by = "";
private _counted = false;

private _aircraft = objNull;
if (!isNull _shooter) then {
    _aircraft = objectParent _shooter;
    if (isNull _aircraft && {_shooter isKindOf "Air"}) then {
        _aircraft = _shooter;
        _shooter = effectiveCommander _aircraft;
    };
};
if (!isNull _aircraft && {_aircraft isKindOf "Air"} && {!(_aircraft isKindOf "ParachuteBase")}
    && {!isNull _shooter} && {alive _shooter} && {alive _aircraft}) then {
    private _playerSides = (allPlayers - entities "HeadlessClient_F") apply { side group _x };
    if ((side group _shooter) in _playerSides) then {
        private _commander = effectiveCommander _aircraft;
        _aircraftClass = typeOf _aircraft;
        _by = groupId group ([_commander, _shooter] select (isNull _commander));
        _counted = true;
    };
} else {
    private _victimPos = getPosATL _victim;
    private _strikes = values (missionNamespace getVariable ["RETROCFF_CAS_STRIKES", createHashMap]);
    private _at = _strikes findIf {
        private _caller = _x getOrDefault ["caller", objNull];
        (isNull _shooter || {_shooter isEqualTo _victim} || {_shooter isEqualTo _caller})
        && {(_victimPos distance2D (_x getOrDefault ["pos", [0, 0, 0]])) <= (_x getOrDefault ["radius", 0])}
    };
    if (_at != -1) then {
        private _strike = _strikes select _at;
        private _caller = _strike getOrDefault ["caller", objNull];
        _aircraftClass = _strike getOrDefault ["aircraft", ""];
        _by = ["", groupId group _caller] select (!isNull _caller);
        _counted = true;
    };
};
if (!_counted) exitWith {};

_victim setVariable ["RW_air_counted", true];

if (_victim isKindOf "CAManBase") then {
    private _row = RW_air_men getOrDefault [_from, [0, []]];
    _row set [0, (_row select 0) + 1];
    if (_by isNotEqualTo "") then { (_row select 1) pushBackUnique _by };
    RW_air_men set [_from, _row];
} else {
    RW_air_destroyed pushBack [
        ["from", _from],
        ["class", typeOf _victim],
        ["grid", [getPosATL _victim] call RW_fnc_posToGrid],
        ["seconds", round time],
        ["aircraft", _aircraftClass],
        ["by", _by]
    ];
};

// Sorted by instruction ID so two exports of the same session list men in the same order.
private _ids = keys RW_air_men;
_ids sort true;
["air", [
    ["men", _ids apply {
        private _row = RW_air_men get _x;
        [["from", _x], ["count", _row select 0], ["by", +(_row select 1)]]
    }],
    ["destroyed", +RW_air_destroyed]
]] call RW_fnc_setResult;

/*
    Keeps on each man the last aircraft that wounded him (RW_air_hit = [aircraft, serverTime]), for
    RW_fnc_airKilled. ACE medical hands EntityKilled the last damage a man took (ace_medical_lastDamageSource and
    lastInstigator), and two kinds of damage carry no shooter after a bomb:
      - a man the bomb only knocks down ragdolls, and the fall or a knock against a tree is damage of its own;
      - ACE frag (ace_frag) bursts a fragmenting round into fragments it creates on the server with no owner, so a
        man a fragment hits, or kills outright, has no killer at all.
    So an aircraft's hit sets RW_air_hit, a hit from anyone else clears it, and damage with no shooter leaves it,
    except a shooterless wound within 5 s of a burst from a player-side aircraft's fragmenting round, inside its
    frag range: that is taken as the aircraft's hit.
    The bursts come from ACE's own explosion event (ace_common_fnc_addExplosionEventHandler, raised where the
    round is local, which ACE frag already has running): rounds whose first shot parent is an aircraft and that
    do damage where they burst are sent to the server, at most four a second per aircraft, and kept 10 s in
    RW_air_blasts [posASL, serverTime, aircraft, range]. The range is ACE frag's for the round, held to 30-150 m.
    Trade-off: any shooterless death in that range within 5 s is the aircraft's, which is right for fragments
    and reflected blasts but would also take a death from a collapsing building. Nothing is added to aircraft
    and no Fired handler is used.
    ACE raises its wound event where the man is local, which can be a player's machine (Kit Carson) or a headless
    client, so the wound part runs on every machine and broadcasts only on a change. The bursts are known on the
    server only, so a fragment wound counts for men the server owns (all the systems' own spawns).
    Without ACE medical the engine's own killer stands and nothing is added. Runs at mission start (postInit).
*/
if (!isClass (configFile >> "CfgPatches" >> "ace_medical_engine")) exitWith {};

if (isServer) then {
    RW_air_blasts = [];
    ["RW_air_blast", {
        params ["_posASL", "_aircraft", "_range"];
        RW_air_blasts = RW_air_blasts select { serverTime - (_x select 1) < 10 };
        RW_air_blasts pushBack [_posASL, serverTime, _aircraft, _range];
    }] call CBA_fnc_addEventHandler;
};

if (!isNil "ace_common_fnc_addExplosionEventHandler") then {
    [{
        params [["_projectile", objNull], ["_posASL", []]];
        if (isNull _projectile || {_posASL isEqualTo []}) exitWith {};
        private _aircraft = (getShotParents _projectile) param [0, objNull];
        if (isNull _aircraft || {!(_aircraft isKindOf "Air")} || {_aircraft isKindOf "ParachuteBase"}) exitWith {};
        // Only a round that does damage where it bursts, the same test ACE frag makes. Fragments and reflected
        // blasts (ace_frag reflectionsEnabled) both carry no owner, so every such round counts, not only the
        // ones frag fragments.
        if (!(_projectile getShotInfo 5)) exitWith {};
        if (serverTime - (_aircraft getVariable ["RW_air_lastBlast", -1]) < 0.25) exitWith {};
        _aircraft setVariable ["RW_air_lastBlast", serverTime];
        // ACE frag's own range for the round, held to 30-150 m so a big bomb doesn't claim every shooterless death
        // far around it.
        private _range = 30;
        if (!isNil "ace_frag_fnc_getFragInfo") then { _range = ((typeOf _projectile) call ace_frag_fnc_getFragInfo) param [0, 30] };
        ["RW_air_blast", [_posASL, _aircraft, (_range max 30) min 150]] call CBA_fnc_serverEvent;
    }] call ace_common_fnc_addExplosionEventHandler;
};

["ace_medical_woundReceived", {
    params ["_unit", "", ["_shooter", objNull]];
    if (isNull _unit || {_shooter isEqualTo _unit}) exitWith {};
    if (isNull _shooter) then {
        // A fragment from a recent burst near him is taken as that aircraft's hit.
        if (!isServer || {RW_air_blasts isEqualTo []}) exitWith {};
        private _pos = getPosASL _unit;
        // The newest burst first.
        private _recent = +RW_air_blasts;
        reverse _recent;
        private _at = _recent findIf { serverTime - (_x select 1) < 5 && {(_pos distance (_x select 0)) <= (_x select 3)} };
        if (_at != -1) then { _shooter = (_recent select _at) select 2 };
    };
    if (isNull _shooter) exitWith {};
    private _aircraft = [objectParent _shooter, _shooter] select (_shooter isKindOf "Air");
    private _old = _unit getVariable ["RW_air_hit", []];
    if (!isNull _aircraft && {_aircraft isKindOf "Air"} && {!(_aircraft isKindOf "ParachuteBase")}) then {
        // A gun run lands many hits a second: the same aircraft is sent again only once a minute.
        if ((_old param [0, objNull]) isNotEqualTo _aircraft || {serverTime - (_old param [1, 0]) > 60}) then {
            _unit setVariable ["RW_air_hit", [_aircraft, serverTime], true];
        };
    } else {
        if (_old isNotEqualTo []) then { _unit setVariable ["RW_air_hit", nil, true] };
    };
}] call CBA_fnc_addEventHandler;

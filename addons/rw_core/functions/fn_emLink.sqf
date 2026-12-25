/*
    Links the owner's munitions to their clacker list. Runs on the owner's machine, because ACE's addClacker shows
    the code there and needs the unit's own items. The RON System may still be giving the loadout back, so it
    retries every 2 seconds, 60 times, until the unit carries each detonator. The tries are counted because the clock
    runs on through the briefing, where sleep does not. A munition with no matching detonator by then stays armed
    and unlinked, and the connect action can still link it.
*/
params [["_unit", objNull, [objNull]], ["_links", [], [[]]]];

if (!hasInterface || {!local _unit}) exitWith {};

[_unit, _links] spawn {
    params ["_unit", "_links"];

    private _tries = 60;
    while { _links isNotEqualTo [] && {_tries > 0} && {alive _unit} && {local _unit} } do {
        private _held = _unit call ace_explosives_fnc_getDetonators;
        private _linked = (_unit getVariable ["ace_explosives_clackers", []]) apply { _x param [0, objNull] };
        _links = _links select {
            _x params ["_explosive", "_detonator"];
            private _keep = !isNull _explosive && {alive _explosive} && {!(_explosive in _linked)};
            if (_keep && {(_held findIf { _x == _detonator }) != -1}) then {
                [_unit, _explosive, _detonator] call ace_explosives_fnc_connectExplosive;
                _keep = false;
            };
            _keep
        };
        _tries = _tries - 1;
        if (_links isNotEqualTo []) then { sleep 2 };
    };
};

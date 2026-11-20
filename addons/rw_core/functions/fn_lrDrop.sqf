/*
    Returns the Destroy or Camp nearest a Logistics Route drop point within _radius, or an empty hashmap when there is
    none. The route looks the site up at each handoff, so the route and the objective can be created in any order.
    Whether the objective is complete does not matter: the handoff is counted either way. _sites defaults to every
    Destroy and Camp on the server.
*/
params [
    ["_pos", [], [[]]],
    ["_radius", 100, [0]],
    ["_sites", (missionNamespace getVariable ["RW_ds_sites", []]) + (missionNamespace getVariable ["RW_cp_sites", []]), [[]]]
];

private _best = createHashMap;
private _bestDistance = _radius;
{
    private _distance = (_x get "pos") distance2D _pos;
    if (_distance <= _bestDistance) then {
        _best = _x;
        _bestDistance = _distance;
    };
} forEach _sites;

_best

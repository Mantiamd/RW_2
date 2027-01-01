/*
    Counts the trees, bushes and other plants on the line from _from to _to (ASL positions), ignoring _ignore1 and
    _ignore2. Returns -1 when the ground or anything that is not a plant is on the line too. Called by RW_fnc_phShot.
*/
params [
    ["_from", [0, 0, 0], [[]], 3],
    ["_to", [0, 0, 0], [[]], 3],
    ["_ignore1", objNull, [objNull]],
    ["_ignore2", objNull, [objNull]]
];

if (isNil "RW_photograph_plantModels") then { RW_photograph_plantModels = createHashMap };

private _plants = [];
private _solid = false;
{
    private _hit = _x select 2;  // objNull for the ground
    if (isNull _hit) exitWith { _solid = true };

    // Judged once per model. The game's, SOG's and RTBF's plants lie in folders named plants or vegetation; a map with
    // plants of its own elsewhere has them as trees and bushes in its terrain.
    private _isPlant = RW_photograph_plantModels getOrDefaultCall [toLower ((getModelInfo _hit) select 1), {
        private _model = toLower ((getModelInfo _hit) select 1);
        "plants" in _model || {"vegetation" in _model}
            || {_hit in (nearestTerrainObjects [_hit, ["TREE", "SMALL TREE", "BUSH"], 5, false, true])}
    }, true];
    if (!_isPlant) exitWith { _solid = true };

    _plants pushBackUnique _hit;
} forEach (lineIntersectsSurfaces [_from, _to, _ignore1, _ignore2, true, -1, "VIEW", "FIRE"]);

[count _plants, -1] select _solid

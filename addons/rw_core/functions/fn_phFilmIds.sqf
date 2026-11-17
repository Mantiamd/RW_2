/*
    Returns the magazine ID of every magazine _unit carries, as the "id/creator" text magazinesDetail gives. The pair
    is unique in the mission, so it tells one film roll (or Soil Sample can) from another of the same class.
    A roll dropped on the ground is turned into an rw_objects world object, and picking that up makes a new magazine
    with a new ID, so dropped film no longer counts as a photo and a dropped can no longer counts as a sample.
*/
params [["_unit", objNull, [objNull]]];

private _ids = [];
{
    private _at = _x find "[id/cr:";
    if (_at != -1) then { _ids pushBack (_x select [_at + 7, (count _x) - _at - 8]) };
} forEach (magazinesDetail _unit);

_ids

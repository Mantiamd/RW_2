/*
    Records an Intel Turn-In's current outcome for the export. Called whenever it changes. "turnIns" lists each
    turn-in in order: the player's name, UID and group callsign, the [classname, count] pairs turned in, the IDs of
    the Photograph objectives whose film was handed in, the recon photos on the film rolls handed in (see
    RW_fnc_phAddToRoll), the Soil Sample objective ID of each full can handed in, and
    when.
*/
params [["_point", createHashMap, [createHashMap]]];

// A turn-in attached to a Home Base reports inside that base's homeBase row, which uses the same ID.
private _base = _point getOrDefault ["base", createHashMap];
if (count _base > 0) exitWith { [_base, _point] call RW_fnc_hbReport };

[_point get "id", [
    ["type", "intelTurnIn"],
    ["grid", _point get "grid"],
    ["itemsTotal", _point get "itemsTotal"],
    ["turnIns", _point get "turnIns"]
]] call RW_fnc_setResult;

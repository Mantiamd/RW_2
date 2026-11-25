/*
    Probe for tools\test-run.ps1 -Mode probe: does a Mobile Mortar crew spawned among the bamboo at Tien Giang
    05000162 and 04960166 (SEAL import) now walk to firing positions and fire, with its spawn cleared 40 m?
    Starts both through the real instruction handler (RW_fnc_mmInstruction) with debug on, firing at 04880029 as
    the import does. triggerSide is civilian, so the player at the hub is never contact. Then waits 15 minutes;
    the mortar's own "RW Mobile Mortar ..." debug lines in the RPT are the result.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
player setCaptive true;
player allowDamage false;

private _ids = [];
{
    _x params ["_id", "_grid"];
    private _instruction = createHashMapFromArray [
        ["type", "mobileMortar"], ["id", _id], ["grid", _grid], ["targetGrid", "04880029"],
        ["triggerSide", "civilian"], ["debug", true]
    ];
    [_instruction] call RW_fnc_mmInstruction;
    _ids pushBack _id;
    format ["started %1 at grid %2", _id, _grid] call _log;
} forEach [["probeMM_A", "05000162"], ["probeMM_B", "04960166"]];

for "_m" from 1 to 15 do {
    sleep 60;
    format ["progress minute %1", _m] call _log;
};

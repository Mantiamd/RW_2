/*
    Test player's machine: places a claymore on a Command trigger (linked to the player's clacker) and an APERS
    pressure-plate mine near _pos, the way a player does through ACE, for the emplace directive in fn_importRun.sqf.
    ACE raises its place event, so RW Emplaced Munitions records them as player-placed. Runs where the player is
    local (remoteExec from the server on a dedicated server, a direct call in single player). Logs each placement
    on the server with "RWT EMPLACE ..." lines.
*/
params ["_pos"];

private _fnc_report = {
    params ["_line"];
    if (isServer) then { diag_log text ("RWT EMPLACE " + _line) } else { [("RWT EMPLACE " + _line)] remoteExec ["RWT_fnc_logServer", 2] };
};

if (!hasInterface || {isNull player}) exitWith { "no local player to place with" call _fnc_report };
// A Command claymore goes into the clacker list only when the placer carries a clacker. addItem fails silently on
// a full loadout (run rwbm_20261126_071721_c1), so each container is tried, and a backpack is forced as a last resort.
if !("ACE_Clacker" in items player) then {
    {
        if !("ACE_Clacker" in items player) then { call _x };
    } forEach [
        { player addItem "ACE_Clacker" },
        { player addItemToUniform "ACE_Clacker" },
        { player addItemToVest "ACE_Clacker" },
        { player addItemToBackpack "ACE_Clacker" },
        { if (backpack player isEqualTo "") then { player addBackpack "B_AssaultPack_rgr" }; (backpackContainer player) addItemCargoGlobal ["ACE_Clacker", 1] }
    ];
};
// ACE reads the detonators from a cached item list that updates a moment later (run rwbm_20261126_072656_c1
// logged none straight after the add), so the placement waits until ACE sees the clacker.
private _until = time + 10;
waitUntil { sleep 0.5; ([player] call ace_explosives_fnc_getDetonators) isNotEqualTo [] || {time > _until} };
format ["clacker carried %1, detonators %2", "ACE_Clacker" in (items player), [player] call ace_explosives_fnc_getDetonators] call _fnc_report;

{
    _x params ["_magazine", "_trigger", "_offset"];
    private _spot = _pos getPos [_offset, getDir player];
    _spot set [2, 0];
    private _explosive = [player, _spot, getDir player, _magazine, _trigger, []] call ace_explosives_fnc_placeExplosive;
    format ["%1 %2 (%3) at %4", ["failed", "placed"] select !isNull _explosive, _magazine, _trigger, _spot apply { round _x }] call _fnc_report;
    sleep 1;
} forEach [
    ["ClaymoreDirectionalMine_Remote_Mag", "Command", 3],
    ["APERSMine_Range_Mag", "PressurePlate", 6]
];
format ["clacker list holds %1", count (player getVariable ["ace_explosives_clackers", []])] call _fnc_report;

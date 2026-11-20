/*
    The players a Waterway Ambush reacts to. Alive and of _side.
    "water": in a boat, or on foot in waterway water (RW_fnc_wyWater). These trigger the site and its kill zone.
    "ground": those, plus anyone on foot on the bank. Aircraft and land vehicles are neither, so a truck on the
    road or a helicopter overhead neither springs the line nor keeps it from despawning. A Covert Disguise player is
    neither: the line would have nobody to shoot.
*/
params [["_side", west, [west]], ["_mode", "water", [""]]];

allPlayers select {
    alive _x && {(side group _x) isEqualTo _side} && {!(_x getVariable ["RW_cd_disguised", false])} && {
        private _vehicle = vehicle _x;
        if (_vehicle isKindOf "Ship") then {
            true
        } else {
            // On foot only. A truck, a helicopter or a static gun does not count as wading or as a bank patrol.
            isNull objectParent _x && {_mode == "ground" || {(getPosATL _x) call RW_fnc_wyWater}}
        }
    }
}

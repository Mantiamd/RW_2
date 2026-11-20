/*
    The players a Near Ambush reacts to: alive, of _side, and on foot. The trigger, the spring checks, the re-arm
    check, the reveal and the flare and suppression anchors all use this list, so a player flying over or driving past
    can neither spring a line nor keep one waiting. A Covert Disguise player is left out the same way: the line would
    have nobody to shoot.
*/
params [["_side", west, [west]]];

allPlayers select {
    alive _x && {(side group _x) isEqualTo _side} && {isNull objectParent _x} && {!(_x getVariable ["RW_cd_disguised", false])}
}

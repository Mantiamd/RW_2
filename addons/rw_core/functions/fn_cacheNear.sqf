/*
    The presence test for systems that keep their units as data while no player is near (cached Foot Patrol and
    Convoy). True when a living player of _side is within _radius of _pos, measured flat.

    _height is the trigger height: a player higher than that above the ground does not count, so an aircraft
    passing over does not bring a cached group onto the map. -1 counts players at any height, which is what the
    despawn check uses so a group is never deleted under a helicopter that can see it.
    A Covert Disguise player keeps his own group's side, so he counts too. Server only.
*/
params [["_pos", [], [[], objNull]], ["_radius", 0, [0]], ["_side", sideUnknown, [sideUnknown]], ["_height", -1, [0]]];

allPlayers findIf {
    alive _x
    && {(side group _x) isEqualTo _side}
    && {(_x distance2D _pos) < _radius}
    // Above ground or the water surface, so a player in a boat on a deep river still counts.
    && {_height < 0 || {((ASLToAGL getPosASL _x) select 2) <= _height}}
} != -1

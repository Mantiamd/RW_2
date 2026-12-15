/*
    The air presence test: true when a living player of _side is in a flying helicopter or plane within _radius of
    _pos, measured flat, at any height. Systems that should be seen from the air (camps, sites, patrols, convoys,
    civilian life) call it beside their ground test with their airRadius setting, so an air crew on recon finds them
    spawned. Systems that must keep to the ground (ambushes, trackers, reinforcements, footprints) never call it.

    Flying means more than 5 m above the ground or the water surface; a helicopter set down counts only as ground.
    A parachute is not an aircraft here. _radius 0 or less turns the test off. Server only.
*/
params [["_pos", [], [[], objNull]], ["_radius", 0, [0]], ["_side", sideUnknown, [sideUnknown]]];

if (_radius <= 0) exitWith { false };

allPlayers findIf {
    alive _x
    && {(side group _x) isEqualTo _side}
    && {(_x distance2D _pos) < _radius}
    && {
        private _vehicle = objectParent _x;
        !isNull _vehicle
        && {_vehicle isKindOf "Helicopter" || {_vehicle isKindOf "Plane"}}
        && {!(_vehicle isKindOf "ParachuteBase")}
        && {((ASLToAGL getPosASL _vehicle) select 2) > 5}
    }
} != -1

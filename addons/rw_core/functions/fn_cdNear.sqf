/*
    True when a disguised player of the trigger's side is inside the trigger. Side triggers go by the unit's own
    side, which is civilian while he is captive, so presence triggers (spawning, ambience) add this to their
    condition and keep working around a disguised player. Checks that look for someone to attack or that the enemy
    has spotted skip him instead, through RW_cd_disguised. Server only, called from trigger conditions.
*/
params [["_trigger", objNull, [objNull]]];

if (isNil "RW_cd_settings" || {isNull _trigger}) exitWith { false };

private _index = ["EAST", "WEST", "GUER", "CIV"] find ((triggerActivation _trigger) select 0);
if (_index == -1) exitWith { false };
private _side = [east, west, independent, civilian] select _index;
// Spawn triggers keep their height above the ground in RW_triggerHeight, with no height on the area itself.
private _height = _trigger getVariable ["RW_triggerHeight", (triggerArea _trigger) select 4];

allPlayers findIf {
    alive _x
    && {_x getVariable ["RW_cd_disguised", false]}
    && {(side group _x) isEqualTo _side}
    && {_x inArea _trigger}
    && {_height < 0 || {((ASLToAGL getPosASL _x) select 2) <= _height}}
} != -1

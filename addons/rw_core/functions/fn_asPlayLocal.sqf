/*
    Plays one mission-folder sound on this machine. local true so the play is not broadcast a second time.
*/
params [
    ["_path", "", [""]],
    ["_pos", [0, 0, 0], [[]]],
    ["_volume", 1, [0]],
    ["_pitch", 1, [0]],
    ["_distance", 100, [0]]
];

if (!hasInterface || {_path isEqualTo ""}) exitWith {};

playSound3D [getMissionPath _path, objNull, false, _pos, _volume, _pitch, _distance, 0, true];

/*
    Plays one random sound from _sounds (file names in \rw_core\sounds\trackers) at _source, heard up to 300 m.
    Server only. playSound3D already reaches every client, so it is called once here; the original sent it to
    each nearby client, and every one of them broadcast it again.
*/
params [["_source", objNull, [objNull]], ["_sounds", [], [[]]]];

if (!isServer || {isNull _source} || {_sounds isEqualTo []}) exitWith {};

playSound3D [format ["\rw_core\sounds\trackers\%1.ogg", selectRandom _sounds], _source, false, getPosASL _source, 5, 1, 300];

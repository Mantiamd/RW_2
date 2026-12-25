/*
    Applies an objective person's name, face and voice. setName, setFace and setSpeaker only take effect on the
    machine that runs them, so the callers send this to every machine with RW_fnc_unitJip, which includes players
    who join later. Empty values keep the unit's own.
*/
params [["_unit", objNull, [objNull]], ["_name", "", [""]], ["_face", "", [""]], ["_speaker", "", [""]]];

if (isNull _unit) exitWith {};

if (_name isNotEqualTo "") then { _unit setName _name };
if (_face isNotEqualTo "") then { _unit setFace _face };
if (_speaker isNotEqualTo "") then { _unit setSpeaker _speaker };

/*
    Returns the destroyed Destroy Comms objective whose comms radius reaches a circle, or an empty hashmap when none
    does. Any overlap counts: the circle is cut when its edge reaches inside the comms radius. Reinforcements passes
    its zone position and trigger radius. _sites defaults to every Destroy Comms objective on the server.
*/
params [
    ["_pos", [], [[]]],
    ["_radius", 0, [0]],
    ["_sites", missionNamespace getVariable ["RW_dc_sites", []], [[]]]
];

private _index = _sites findIf {
    (_x get "status") == "destroyed" && {((_x get "commsPos") distance2D _pos) <= (_x get "commsRadius") + _radius}
};

if (_index == -1) exitWith { createHashMap };
_sites select _index

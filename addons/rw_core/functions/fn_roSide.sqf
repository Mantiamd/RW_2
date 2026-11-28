/*
    The side name stored in a RON save. str side returns GUER for independent, which the import would reject.
    Emplaced Munitions uses it for the same reason.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit) exitWith { "" };

switch (side group _unit) do {
    case east: { "east" };
    case west: { "west" };
    case independent: { "independent" };
    case civilian: { "civilian" };
    default { "" };
};

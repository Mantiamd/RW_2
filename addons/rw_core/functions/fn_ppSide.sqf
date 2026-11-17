/*
    The side name stored in a player record. str side returns GUER for independent, which the import would reject.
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

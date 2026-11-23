/*
    Server-side init for the Ignore Aircraft module: a mission-wide layer over every AI group of one side,
    editor-placed or spawned by any system. Those groups ignore hostile aircraft that are high or fast, so a
    helicopter or jet passing over does not pull them off their waypoints or away from the players on the ground.
    An aircraft that is low and slow (landing, hovering, extracting) stays a target.
    Settings come from the import file's ignoreAircraft section when it exists, otherwise from Eden.

    It is settings-only, like AI Tweaks: no instruction, ID or result.

    Groups must stay local to the server, because ignoreTarget works where the group is local. Groups on other
    machines are skipped.

    Anti-aircraft crews are left out by classname (exemptClassnames), and so is any group crewing a gun Smarter AA
    manages. Overrides: RW_ia_exempt true on a group leaves it out; RW_ia_ignore true or false on an aircraft fixes
    its answer whatever its height and speed.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_ia_active", false]) exitWith {
    ["Multiple Ignore Aircraft modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_ia_active = true;

// When the import file has a section it replaces the Eden values entirely, as Player Options does.
private _import = ["ignoreAircraft"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_iaParseSettings;

RW_ia_settings = _settings;
RW_ia_side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));
// Whether an aircraft class is always ignored. Hashmap keys can't be objects, so this is keyed by typeOf.
RW_ia_airTypes = createHashMap;

[{ call RW_fnc_iaTick }, 1] call CBA_fnc_addPerFrameHandler;

if (_settings get "debug") then {
    diag_log format ["RW Ignore Aircraft: on for %1. Ignored above %2 m or faster than %3 km/h, %4 always ignored aircraft classes, %5 exempt classes, restore behaviour %6.",
        _settings get "side", _settings get "ignoreHeight", _settings get "ignoreSpeed",
        count (_settings get "aircraftClassnames"), count (_settings get "exemptClassnames"), _settings get "restoreBehaviour"];
};

true

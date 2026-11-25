/*
    Server, single player only: unattended MAPINDEX-mode run. Started by initServer.sqf when rwt\autorun.txt exists
    and starts with "mapindex". The runner writes that flag into its run copy of this mission, never into RW_2.

    Creates a Map Index module with its default settings, waits for its scan to finish, writes the index to the RPT
    in chunks, then ends the mission. Every line is "RWT MAPINDEX ..." or "RWT AUTO ..." written with diag_log text;
    the module's own progress lines start with "RW Map Index:".
*/
if (!isServer || {!hasInterface} || {isMultiplayer}) exitWith {
    diag_log "RWT AUTO skipped: the map index run needs single player.";
};

private _log = { diag_log text _this };
if (fileExists "rwt\runid.txt") then {
    format ["RWT RUN ID %1", ((loadFile "rwt\runid.txt") splitString (toString [32, 9, 10, 13])) joinString ""] call _log;
};
format ["RWT AUTO start at %1 s", round time] call _log;

// A logic with no variables set makes the module read every setting at its config default.
missionNamespace setVariable ["RW_mapIndex_text", nil];
private _logic = (createGroup sideLogic) createUnit ["Logic", [worldSize / 2, worldSize / 2, 0], [], 0, "NONE"];
[_logic, [], true] call RW_fnc_moduleMapIndex;
waitUntil { sleep 5; !isNil "RW_mapIndex_text" };

private _text = missionNamespace getVariable "RW_mapIndex_text";
// The index can outgrow the largest SQF array, so it is cut by string select rather than toArray. forceUnicode
// makes count and select work in characters, so a multi-byte letter is never cut in half.
forceUnicode 1;
private _chars = count _text;
private _parts = (ceil (_chars / 900)) max 1;
// toFixed keeps large counts out of scientific notation, which the runner could not read.
format ["RWT MAPINDEX begin %1", _chars toFixed 0] call _log;
for "_p" from 0 to (_parts - 1) do {
    // Set again because the loop body is its own scope; select is the only string command on the next line.
    forceUnicode 0;
    ("RWT MAPINDEX line " + str (_p + 1) + " " + (_text select [_p * 900, 900])) call _log;
};
format ["RWT MAPINDEX end %1", _chars toFixed 0] call _log;

format ["RWT AUTO done at %1 s", round time] call _log;
sleep 2;
endMission "END1";

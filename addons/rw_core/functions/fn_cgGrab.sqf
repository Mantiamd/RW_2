/*
    Grabs the composition around the local player: every placed object within the grab radius except units,
    crewed vehicles, modules and skipped classes. Copies it to the clipboard as composition data, logs it to the RPT
    and marks the grabbed objects for a few seconds. Called from the ACE self-interaction on the host.
*/
if (!hasInterface) exitWith {};

private _settings = missionNamespace getVariable "RW_compositionGrabber_settings";
if (isNil "_settings") exitWith {};

private _radius = _settings get "radius";
private _skip = _settings get "skipClassnames";
private _origin = getPosATL player;

// Objects placed as simple objects in Eden are not mission objects, so they are collected separately.
private _objects = ((allMissionObjects "All") + (allSimpleObjects [])) select {
    private _class = toLower typeOf _x;
    _x distance2D _origin <= _radius
        && {isClass (configFile >> "CfgVehicles" >> _class)}
        && {!(_x isKindOf "CAManBase")}
        && {!(_x isKindOf "Logic")}
        && {(crew _x) isEqualTo []}
        && {isNull attachedTo _x}
        && {!(_class in _skip)}
};

private _fnc_tell = {
    private _message = "RW Composition Grabber: " + _this;
    hint _message;
    systemChat _message;
};

if (_objects isEqualTo []) exitWith {
    (format ["no placed objects within %1 m of you.", _radius]) call _fnc_tell;
};

([_objects apply { [typeOf _x, getPosATL _x, getDir _x] }, _settings get "targetClassnames"] call RW_fnc_cgBuild) params ["_entries", "_targetIndex"];

// One entry per line so the text stays readable in the Eden paste field and in the backend library.
private _text = "[" + endl + ((_entries apply { "    " + str _x }) joinString ("," + endl)) + endl + "]";
copyToClipboard _text;
diag_log format ["RW Composition Grabber: %1 objects at grid %2:", count _entries, [_origin] call RW_fnc_posToGrid];
// One RPT entry per line: a log line is cut off after about 1000 characters.
{ diag_log text _x } forEach (_text splitString endl);

private _target = [objNull, _objects select _targetIndex] select (_targetIndex != -1);
private _targetNote = switch (true) do {
    case (!isNull _target): { format ["target %1", typeOf _target] };
    case ((_settings get "targetClassnames") isEqualTo []): { "no target classnames set, so no target is marked" };
    default { "no target class found, so no target is marked" };
};
(format ["%1 objects within %2 m copied to the clipboard, %3. Green marks grabbed objects, red the target.", count _entries, _radius, _targetNote]) call _fnc_tell;

RW_compositionGrabber_highlight = [_objects, _target, diag_tickTime + 8];
if (isNil "RW_compositionGrabber_drawHandler") then {
    RW_compositionGrabber_drawHandler = addMissionEventHandler ["Draw3D", {
        RW_compositionGrabber_highlight params ["_objects", "_target", "_until"];
        if (diag_tickTime > _until) exitWith {};
        {
            if (!isNull _x) then {
                drawIcon3D ["\a3\ui_f\data\map\markers\military\dot_ca.paa", [[0, 1, 0, 1], [1, 0, 0, 1]] select (_x isEqualTo _target),
                    (ASLToAGL getPosASL _x) vectorAdd [0, 0, 1], 0.6, 0.6, 0];
            };
        } forEach _objects;
    }];
};

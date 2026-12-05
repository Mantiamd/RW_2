/*
    Watches for enemy soldiers brought into a Home Base as prisoners, for the fixed result "prisoners". Runs every
    2 s as a CBA per-frame handler from the first Home Base (RW_fnc_hbCreate).

    A man counts once, the first time he is at the same time alive, handcuffed by ACE and inside any base's
    exclusion cylinder, and his side is not civilian and is hostile to a player's side. An HVT or POW captive is left out
    because its objective reports it. He stays reported if he dies afterwards: he was brought back alive.
    His side and takenGrid are read when this scan first sees him handcuffed, so takenGrid is within 2 s of where
    he was cuffed. Credit goes to the escort, then the vehicle's commander, then the nearest player within 25 m, as
    RW_fnc_objectiveCaptive does, by group callsign only. Rows stay in the order the men were brought in.
    Server only.
*/
if (!isServer || {isNil "RW_pr_rows"}) exitWith {};

private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x };
if (_players isEqualTo []) exitWith {};
private _playerSides = _players apply { side group _x };
private _areas = missionNamespace getVariable ["RW_hb_areas", []];
private _changed = false;

{
    private _unit = _x;
    if (!(_unit getVariable ["RW_pr_counted", false]) && {isNil { _unit getVariable "RW_captive" }}) then {
        // Read once, while he is still in his own group: a dead or emptied group reports as civilian.
        if (isNil { _unit getVariable "RW_pr_side" }) then {
            _unit setVariable ["RW_pr_side", side group _unit];
            _unit setVariable ["RW_pr_takenGrid", [getPosATL _unit] call RW_fnc_posToGrid];
        };
        private _side = _unit getVariable "RW_pr_side";

        private _unitPos = getPosATL _unit;
        private _base = _areas findIf {
            _x params ["", "_centre", "", "_radius", "_height"];
            [_unitPos, _centre, _radius, _height] call RW_fnc_hbContains
        };

        // Hostile as Arma counts it (friendship below 0.6), so a cuffed ally on a third side is not a prisoner.
        if (_base != -1 && {_side isNotEqualTo civilian} && {_playerSides findIf { (_x getFriend _side) < 0.6 } != -1}) then {
            private _by = objNull;
            private _escort = attachedTo _unit;
            if (isPlayer _escort) then { _by = _escort } else {
                private _vehicle = objectParent _unit;
                private _commander = [effectiveCommander _vehicle, objNull] select (isNull _vehicle);
                if (isPlayer _commander) then { _by = _commander } else {
                    private _best = 25;
                    {
                        private _distance = _x distance _unit;
                        if (_distance <= _best) then { _best = _distance; _by = _x };
                    } forEach _players;
                };
            };

            _unit setVariable ["RW_pr_counted", true];
            RW_pr_rows pushBack [
                ["class", typeOf _unit],
                ["side", toLower str _side],
                ["from", _unit getVariable ["RW_from", ""]],
                ["takenGrid", _unit getVariable ["RW_pr_takenGrid", ""]],
                ["base", (_areas select _base) select 0],
                ["broughtAt", round time],
                ["by", ["", groupId group _by] select (!isNull _by)]
            ];
            _changed = true;
        };
    };
} forEach (allUnits select { alive _x && {_x getVariable ["ace_captives_isHandcuffed", false]} });

if (_changed) then {
    ["prisoners", [["prisoners", +RW_pr_rows]]] call RW_fnc_setResult;
};

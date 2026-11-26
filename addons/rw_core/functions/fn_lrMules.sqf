/*
    Logistics Route mules: route-side men in civilian clothes who look unarmed, the Bad Civi idea. They are not
    civilian side, so killing or capturing one counts as a logistics loss rather than a civilian death. Server only;
    mules are created on the server and stay local there.

    ["setup", _units, _settings]: strips each man's weapons and gives him a pack from packClassnames, emptied and
        filled with as many of one packItems class (picked at random per man) as it holds, up to 40.
    ["check", _route, _load, _carrying]: once a trigger-side man comes within revealDistance of a carrying mule,
        every carrying mule of the load reveals. Each goes into his own group so they never fight as a squad, and
        rolls pistolChance: he draws a pistol through RW_fnc_bcTry "arm", or drops his pack and runs.
*/
params [["_mode", "", [""]]];

if (!isServer) exitWith {};

if (_mode == "setup") exitWith {
    params ["", ["_units", [], [[]]], ["_settings", createHashMap, [createHashMap]]];
    private _packs = _settings get "packClassnames";
    {
        removeAllWeapons _x;
        private _unit = _x;
        { _unit removeMagazine _x } forEach magazines _unit;
        if (_packs isNotEqualTo []) then {
            removeBackpackGlobal _unit;
            _unit addBackpackGlobal (selectRandom _packs);
            // A pack class may come preloaded, so it is emptied first and carries only the one load.
            clearAllItemsFromBackpack _unit;
            private _items = _settings get "packItems";
            if (_items isNotEqualTo []) then {
                private _item = selectRandom _items;
                for "_i" from 1 to 40 do {
                    if !(_unit canAddItemToBackpack _item) exitWith {};
                    _unit addItemToBackpack _item;
                };
            };
        };
        _unit allowFleeing 0;
    } forEach _units;
};

if (_mode != "check") exitWith {};
params ["", ["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]], ["_carrying", [], [[]]]];

if (_carrying isEqualTo []) exitWith {};
private _settings = _route get "settings";
private _distance = _settings get "revealDistance";
private _enemy = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

private _threat = objNull;
{
    private _mule = _x;
    private _near = (_mule nearEntities ["CAManBase", _distance]) select {
        alive _x && {side group _x isEqualTo _enemy} && {!(_x getVariable ["RW_cd_disguised", false])}
    };
    if (_near isNotEqualTo []) exitWith { _threat = _near select 0 };
} forEach _carrying;
if (isNull _threat) exitWith {};

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
{
    private _unit = _x;
    _unit setVariable ["RW_lr_revealed", true];
    _unit enableAI "MOVE";
    private _own = createGroup [_side, true];
    [_unit] joinSilent _own;

    if (random 100 < (_settings get "pistolChance")) then {
        ["arm", _unit, _settings get "pistolClassname", _settings get "pistolMagazine", 2, false, _settings get "debug", _settings get "triggerSide", _distance] call RW_fnc_bcTry;
    } else {
        // The pack is left on the ground where he dropped it, with what he carried in it, so players can search it.
        private _pack = backpack _unit;
        if (_pack isNotEqualTo "") then {
            private _contents = backpackItems _unit;
            private _holder = createVehicle ["GroundWeaponHolder", getPosATL _unit, [], 0, "CAN_COLLIDE"];
            _holder addBackpackCargoGlobal [_pack, 1];
            removeBackpackGlobal _unit;
            private _dropped = (everyBackpack _holder) param [0, objNull];
            if (!isNull _dropped) then {
                clearMagazineCargoGlobal _dropped;
                clearItemCargoGlobal _dropped;
                clearWeaponCargoGlobal _dropped;
                {
                    if (isClass (configFile >> "CfgMagazines" >> _x)) then {
                        _dropped addMagazineCargoGlobal [_x, 1];
                    } else {
                        _dropped addItemCargoGlobal [_x, 1];
                    };
                } forEach _contents;
            };
        };
        _own setBehaviour "AWARE";
        _own setCombatMode "BLUE";
        _own setSpeedMode "FULL";
        _unit doMove (_unit getPos [200, _threat getDir _unit]);
    };
} forEach _carrying;

if (_settings get "debug") then {
    diag_log format ["RW Logistics Route '%1': load %2 mules revealed by %3.", _route get "id", _load get "n", name _threat];
};

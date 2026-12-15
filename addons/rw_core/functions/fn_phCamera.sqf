/*
    Hooks the SOG Prairie Fire camera (vn_camera_01) on each player machine, including players who join later.
    With a _class, photos also look for Photograph targets of that class up to _maxDistance meters away (sent by
    RW_fnc_phCreate). With _recon, a hashmap of recon photo settings, photos also record enemy troops, vehicles and
    dead in frame (sent by RW_fnc_itAttach, because recon film only counts at an Intel Turn-In).
*/
params [["_class", "", [""]], ["_maxDistance", 0, [0]], ["_recon", createHashMap, [createHashMap]]];

if (!hasInterface) exitWith {};

if (isNil "RW_photograph_classes") then {
    RW_photograph_classes = createHashMap;

    // The camera raises no Fired event, and a fire key press is not always a picture; SOG raises this one for each
    // picture actually taken.
    [missionNamespace, "vn_photoCamera_pictureTaken", {
        if (currentWeapon player == "vn_camera_01") then { [player] call RW_fnc_phShot };
    }] call BIS_fnc_addScriptedEventHandler;
};

if (count _recon > 0) then { RW_photograph_recon = _recon };

if (_class isEqualTo "") exitWith {};

// Sites of one class can allow different distances, and the search has to reach the farthest.
RW_photograph_classes set [_class, (RW_photograph_classes getOrDefault [_class, 0]) max _maxDistance];

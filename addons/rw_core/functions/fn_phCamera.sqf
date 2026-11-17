/*
    Makes photos taken with the SOG Prairie Fire camera (vn_camera_01) look for Photograph targets of _class up to
    _maxDistance meters away. Runs on each player machine, including players who join later; sent by RW_fnc_phCreate.
*/
params [["_class", "", [""]], ["_maxDistance", 0, [0]]];

if (!hasInterface) exitWith {};

if (isNil "RW_photograph_classes") then {
    RW_photograph_classes = createHashMap;

    // The camera raises no Fired event, and a fire key press is not always a picture; SOG raises this one for each
    // picture actually taken.
    [missionNamespace, "vn_photoCamera_pictureTaken", {
        if (currentWeapon player == "vn_camera_01") then { [player] call RW_fnc_phShot };
    }] call BIS_fnc_addScriptedEventHandler;
};

// Sites of one class can allow different distances, and the search has to reach the farthest.
RW_photograph_classes set [_class, (RW_photograph_classes getOrDefault [_class, 0]) max _maxDistance];

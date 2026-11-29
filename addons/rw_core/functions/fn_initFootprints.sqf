/*
    postInit: starts the footprint system on every machine. Foot Patrols and Area Patrols with "footprints" on
    leave prints that any player can see, with no special action.

    Server: keeps every print as data (RW_ft_store: key -> [x, y, dir, tiles, texture index]) with the time it was
    made (RW_ft_time), and runs RW_fnc_ftServerLoop, which adds prints as patrols walk (cached Foot Patrols too)
    and removes them after 45 minutes. Changes go to every client in one batch per pass (RW_fnc_ftApply), and a
    client that joins later asks for the lot (RW_fnc_ftSync).

    Clients: keep their copy (RW_ft_c) and draw only the prints within 30 m of the player as local flat texture
    panels (RW_fnc_ftDraw), so far-off prints cost nothing and nothing goes over the network per frame.
    No grass cutter is used: prints are meant to be hard to see and mostly show on bare ground, trails and tracks.
*/
// Texture index -> texture. 0 boot (NVA and everyone not VC), 1 tire sandal, 2 bare feet.
RW_ft_textures = [
    "\rw_objects\data\tx\rw_foot_nva_boot_mud_ca.paa",
    "\rw_objects\data\tx\rw_foot_sandal_mud_ca.paa",
    "\rw_objects\data\tx\rw_foot_bare_mud_ca.paa"
];

if (isServer) then {
    RW_ft_store = createHashMap;
    RW_ft_time = createHashMap;
    // Cached Foot Patrols whose data entities leave prints too: [patrol, settings] (RW_fnc_fpCreate).
    if (isNil "RW_ft_patrols") then { RW_ft_patrols = [] };
    [] spawn RW_fnc_ftServerLoop;
};

if (hasInterface) then {
    RW_ft_c = createHashMap;
    RW_ft_obj = createHashMap;
    [] spawn {
        waitUntil { !isNull player };
        [] remoteExecCall ["RW_fnc_ftSync", 2];
        while { true } do {
            call RW_fnc_ftDraw;
            sleep 1.5;
        };
    };
};

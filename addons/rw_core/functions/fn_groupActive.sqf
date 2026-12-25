/*
    True while a group has a man who is alive and not handcuffed. Prisoners stay in their group until it is cleaned
    up (RW_fnc_removeSpawned), so a plain alive check would let one hold a spawn slot or keep a hunt going.
*/
params [["_group", grpNull, [grpNull]]];

(units _group) findIf { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} } != -1

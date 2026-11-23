// RW Test: build the ACE menu and the diary checklist for this player.
params ["_player", "_didJIP"];

// mission.sqm cannot know the terrain height at the hub, so the slot is placed at a guess and dropped to the ground here.
if (!_didJIP && {vehicle player == player}) then {
    private _pos = getPosATL player;
    player setPosATL [_pos select 0, _pos select 1, 0];
};

call RWT_fnc_menu;
call RWT_fnc_diary;

systemChat "RW Test: open ACE self-interaction > RW Test. The checklist is in the map diary.";

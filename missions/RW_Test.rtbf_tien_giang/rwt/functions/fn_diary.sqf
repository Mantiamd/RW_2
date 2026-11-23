/*
    Client: writes the RW Test checklist into the map diary, one page per catalog category plus a how-to page.
    Diary records are added newest on top, so they are created in reverse order.
*/
if (!hasInterface) exitWith {};

player createDiarySubject ["RWT", "RW Test"];

private _pages = +(call RWT_fnc_catalog);
reverse _pages;
{
    _x params ["", "_title", "_entries"];
    private _text = [];
    {
        _text pushBack format ["<font size='16'>%1</font> <font color='#999999'>(%2)</font>", _x get "title", _x get "key"];
        { _text pushBack ("- " + _x) } forEach (_x get "checks");
        _text pushBack "";
    } forEach _entries;
    player createDiaryRecord ["RWT", [_title, _text joinString "<br/>"]];
} forEach _pages;

player createDiaryRecord ["RWT", ["How to use", ([
    "Everything is in the ACE self-interaction menu under <font color='#ffcc66'>RW Test</font>.",
    "",
    "Each system has: Spawn at site (the catalog grid), Spawn at map click (systems that do not need a road or river),",
    "Teleport near (just outside the trigger, so it spawns as you walk in), Teleport onto site, Show result (what #rwexport would send),",
    "What to check, and Mark passed or failed.",
    "",
    "The hub facilities (Home Base, Intel Turn-In, Arsenal, Spectator, JIP, rations, STABO) start on their own at mission start.",
    "AI Crew is for boats, so spawn it on the river from its entry.",
    "Campaign Core and the mission-wide modules (Player Options, AI Tweaks, Radio, Weather and the rest) are placed in the mission and are always on.",
    "",
    "Spawning the same system again gives it the ID suffix _2, _3 and so on.",
    "Every spawn reports PASS when no RW warning followed within 3 s, otherwise WARN with the warnings in chat.",
    "",
    "Tools: health check, smoke test (spawns every system), copy report (verdicts, spawns and warnings to the clipboard),",
    "debug markers, god mode, hidden from AI (captive, so RW triggers ignore you too), heal, arsenal, Zeus, time skip and multiplier, delete AI.",
    "",
    "Everything is logged to the RPT with the prefix RWT."
] joinString "<br/>")]];

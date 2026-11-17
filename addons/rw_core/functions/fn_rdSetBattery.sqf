/*
    Sets one radio's remaining talk time, in seconds, and publishes it. Server only.

    _replaced counts a player fitting a fresh battery. A drained call passes false. The level is clamped to the
    configured capacity so a client cannot grant itself more than a full battery.
*/
params [["_radioId", "", [""]], ["_level", 0, [0]], ["_replaced", false, [true]]];

if (!isServer || {_radioId isEqualTo ""} || {isNil "RW_rd_settings"}) exitWith {};

private _capacity = RW_rd_settings get "batteryCapacity";
RW_rd_batteries set [_radioId, (_level max 0) min _capacity];
publicVariable "RW_rd_batteries";

if (_replaced) then {
    RW_rd_result set ["batteriesReplaced", (RW_rd_result get "batteriesReplaced") + 1];
};

[] call RW_fnc_rdReport;

if (RW_rd_settings get "debug") then {
    diag_log format ["RW Radio: battery %1 is %2s%3.", _radioId, (RW_rd_batteries get _radioId) toFixed 1,
        ["", " after a replacement"] select _replaced];
};

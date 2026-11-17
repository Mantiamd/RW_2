/*
    Records the Eldest Son result under the fixed ID "eldestSon". Called whenever the status, chance or a count changes.
*/
if (isNil "RW_es_result") exitWith {};

private _result = RW_es_result;
["eldestSon", [
    ["type", "eldestSon"],
    ["status", _result get "status"],
    ["side", _result get "side"],
    ["chance", _result get "chance"],
    ["maxChance", _result get "maxChance"],
    ["itemsPlanted", _result get "itemsPlanted"],
    ["detonations", _result get "detonations"]
]] call RW_fnc_setResult;

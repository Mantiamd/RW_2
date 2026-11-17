/*
    Records the Smarter AA result for the export under the fixed ID "smarterAA". Called whenever it changes.
*/
["smarterAA", [
    ["type", "smarterAA"],
    ["detected", RW_aa_result get "detected"],
    ["contacts", RW_aa_result get "contacts"],
    ["aircraftKilled", count (RW_aa_result get "kills")],
    ["kills", RW_aa_result get "kills"]
]] call RW_fnc_setResult;

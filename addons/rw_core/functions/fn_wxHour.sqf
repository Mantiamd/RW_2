/*
    Hour for a time preset, or -1 when the preset should leave the mission clock alone.
*/
params [["_preset", "", [""]]];

switch (_preset) do {
    case "dawn": { 5 };
    case "morning": { 8 };
    case "noon": { 12 };
    case "afternoon": { 15 };
    case "dusk": { 19 };
    case "night": { 22 };
    case "midnight": { 0 };
    default { -1 };
}

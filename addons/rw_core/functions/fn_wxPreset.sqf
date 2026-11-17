/*
    Weather preset as overcast, rain, lightning and fog density. Unknown presets return an empty list.
    Fog decay and base height are applied by RW_fnc_wxApply; they are not part of the preset.
*/
params [["_preset", "", [""]]];

switch (_preset) do {
    case "clear": { [0, 0, 0, 0] };
    case "overcast": { [0.7, 0, 0, 0] };
    case "lightrain": { [0.75, 0.3, 0, 0] };
    case "thunderstorm": { [1, 1, 1, 0] };
    case "fog": { [0.3, 0, 0, 0.3] };
    case "densefog": { [0.5, 0, 0, 0.7] };
    default { [] };
}

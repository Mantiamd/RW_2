/*
    Builds a village's residents as data records. No unit exists yet: RW_fnc_caSpawn creates them while a player is
    near, so the village costs nothing the rest of the time. Returns the list of resident hashmaps.

    Each resident has a class, a job (fieldWorker, fisherman or wanderer), a bed in a home, his own wake and bed time
    offsets, and what he will say when asked. How he answers is rolled once here, so asking again cannot change it:
    "refuse" (does not want to get involved), "nothing" (knows nothing useful) or "knows" (tells about "topic").
    A job with no workplace is left out and its share goes to the others; with no share left everyone wanders.
*/
params [["_settings", createHashMap, [createHashMap]], ["_homes", [], [[]]]];

private _population = ((count _homes) * (_settings get "peoplePerHome")) min (_settings get "maxCivilians");

private _weights = [];
if ((_settings get "fields") isNotEqualTo []) then { _weights append ["fieldWorker", _settings get "fieldWorkerShare"] };
if ((_settings get "spots") isNotEqualTo []) then { _weights append ["fisherman", _settings get "fishermanShare"] };
_weights append ["wanderer", _settings get "wandererShare"];

private _total = 0;
for "_i" from 1 to (count _weights - 1) step 2 do { _total = _total + (_weights select _i) };
if (_total <= 0) then { _weights = ["wanderer", 1] };

// Shuffled so the first residents do not all fill the homes nearest the centre.
private _order = _homes call BIS_fnc_arrayShuffle;
private _homeCount = count _order;

private _residents = [];
for "_i" from 0 to (_population - 1) do {
    private _home = _order select (_i mod _homeCount);
    private _positions = _home get "positions";
    // A second resident of the same home takes the next roofed position, so two people do not share a bed.
    private _bed = _positions select ((floor (_i / _homeCount)) mod (count _positions));

    private _job = selectRandomWeighted _weights;
    private _workIndex = switch (_job) do {
        case "fieldWorker": { floor random (count (_settings get "fields")) };
        case "fisherman": { floor random (count (_settings get "spots")) };
        default { -1 };
    };

    // An empty job list keeps an older import working: it only named the shared civilian classes.
    private _classes = _settings get (_job + "Classnames");
    if (_classes isEqualTo []) then { _classes = _settings get "civilianClassnames" };

    private _roll = random 100;
    private _disposition = if (_roll < (_settings get "refuseChance")) then {
        "refuse"
    } else {
        ["nothing", "knows"] select ((random 100) < (_settings get "talkChance"))
    };

    _residents pushBack createHashMapFromArray [
        ["id", _i],
        ["job", _job],
        ["class", selectRandom _classes],
        ["building", _home get "building"],
        ["home", _bed],
        ["workIndex", _workIndex],
        ["wakeAt", (_settings get "wakeOffset") + (random (_settings get "jitter"))],
        ["bedAt", (_settings get "bedOffset") + (random (_settings get "jitter"))],
        ["disposition", _disposition],
        ["topic", selectRandom ["objective", "opfor"]],
        ["reply", ""],
        ["givenTopic", "nothing"],
        ["givenAbout", ""],
        ["talkedTo", []],
        ["toldTo", []],
        ["dead", false],
        ["unit", objNull],
        ["mat", objNull],
        ["state", ""],
        ["pose", ""],
        ["after", "work"],
        ["dest", []],
        ["until", 0],
        ["panicUntil", 0],
        ["posed", false],
        ["talkUntil", 0],
        ["talkHeld", false],
        ["talkDir", -1]
    ];
};

_residents

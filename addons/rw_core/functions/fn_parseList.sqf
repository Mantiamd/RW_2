/*
    Turns a text field from an Eden module into a list of lowercase strings.
    Splits on commas, spaces and line breaks so mission makers can paste lists in whatever form they have.
    Lowercased because typeOf and face can differ in case from what was typed.
*/
params [["_text", "", [""]]];

// Comma, space, tab, line feed and carriage return.
private _separators = ", " + toString [9, 10, 13];

(_text splitString _separators) apply { toLower _x }

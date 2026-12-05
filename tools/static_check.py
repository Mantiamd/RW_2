"""Offline checks for RW_2 that need no game: CfgFunctions entries and their files, function names used in code,
SQF and config bracket/quote balance, macro argument counts (a comma in a tooltip splits a macro argument), in-mod file
references, the character face addons, the RW Test catalog and the example import files (format, handlers, ids, grids on the map).
Read-only. Prints FAIL/WARN/INFO/PASS lines and exits 1 when anything fails.
Usage: python tools/static_check.py [repo root]
       python tools/static_check.py --import <rw_import.txt> [repo root]
           Checks only that import file, as the E2E harness needs it (see tools/TEST_HARNESS.md).
"""
import os, re, sys, glob, json

_args = sys.argv[1:]
IMPORT_FILE = None
if "--import" in _args:
    _i = _args.index("--import")
    if _i + 1 >= len(_args):
        sys.exit("--import needs a file path")
    IMPORT_FILE = os.path.abspath(_args[_i + 1])
    del _args[_i:_i + 2]
ROOT = _args[0] if _args else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def _world_sizes():
    # Each map's size comes from its map index header in examples/, so the grid check follows the indexes.
    sizes = {}
    for f in glob.glob(os.path.join(ROOT, "examples", "*_map_index", "*.txt")):
        with open(f, encoding="utf-8", errors="replace") as fh:
            head = fh.read(4096)
        m = re.search(r'\["map",\s*"([^"]+)"\],\s*\["worldSize",\s*(\d+)\]', head)
        if m:
            sizes.setdefault(m.group(1), int(m.group(2)))
    return sizes

WORLD_SIZES = _world_sizes()
# The catalog and the mission's own import are on Tien Giang.
WORLD = WORLD_SIZES.get("rtbf_tien_giang", 10240)
results = []

def out(level, check, msg):
    results.append((level, check, msg))

def read(p):
    with open(p, encoding="utf-8-sig", errors="replace") as f:
        return f.read()

def rel(p):
    # A file outside the repo (an --import file, possibly on another drive) keeps its full path.
    try:
        r = os.path.relpath(p, ROOT)
    except ValueError:
        return p
    return p if r.startswith("..") else r.replace("\\", "/")

# ---------------------------------------------------------------- SQF / config lexing
def strip_code(text, sqf=True):
    """Blank out comments and string literals, keeping newlines so line numbers survive.
    Returns (code, problems). SQF strings: "..." and '...' with doubled quote escapes."""
    res = []
    probs = []
    i, n, line = 0, len(text), 1
    while i < n:
        c = text[i]
        if c == "\n":
            line += 1; res.append(c); i += 1; continue
        if text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j == -1 else j
            res.append(" " * (j - i)); i = j; continue
        if text.startswith("/*", i):
            j = text.find("*/", i + 2)
            if j == -1:
                probs.append((line, "unterminated /* comment")); break
            seg = text[i:j + 2]
            res.append(re.sub(r"[^\n]", " ", seg)); line += seg.count("\n"); i = j + 2; continue
        if c == "#" and (i == 0 or text[i - 1] == "\n"):
            # preprocessor line (with continuations) - keep only newlines
            j = i
            while True:
                k = text.find("\n", j)
                if k == -1: k = n; break
                if text[k - 1] == "\\" or (text[k - 1] == "\r" and text[k - 2] == "\\"):
                    j = k + 1; continue
                break
            seg = text[i:k]
            res.append(re.sub(r"[^\n]", " ", seg)); line += seg.count("\n"); i = k; continue
        if c == '"' or (c == "'" and sqf):
            q = c; j = i + 1; start = line
            while True:
                if j >= n:
                    probs.append((start, "unterminated string")); j = n; break
                if text[j] == q:
                    if j + 1 < n and text[j + 1] == q:
                        j += 2; continue
                    break
                j += 1
            seg = text[i:j + 1]
            res.append(q + re.sub(r"[^\n]", " ", seg[1:-1]) + (q if len(seg) > 1 else ""))
            line += seg.count("\n"); i = j + 1; continue
        res.append(c); i += 1
    return "".join(res), probs

PAIRS = {")": "(", "]": "[", "}": "{"}
def bracket_problems(code):
    stack, probs, line = [], [], 1
    for ch in code:
        if ch == "\n": line += 1
        elif ch in "([{": stack.append((ch, line))
        elif ch in ")]}":
            if not stack or stack[-1][0] != PAIRS[ch]:
                probs.append((line, f"unexpected '{ch}'" + (f" (open '{stack[-1][0]}' from line {stack[-1][1]})" if stack else "")))
                if stack: stack.pop()
            else:
                stack.pop()
    for ch, l in stack:
        probs.append((l, f"'{ch}' never closed"))
    return probs

# ---------------------------------------------------------------- simple-array parser (parseSimpleArray subset)
class ParseError(Exception): pass

def parse_simple(text):
    i = 0; n = len(text)
    def ws():
        nonlocal i
        while i < n and text[i] in " \t\r\n": i += 1
    def val():
        nonlocal i
        ws()
        if i >= n: raise ParseError("unexpected end")
        c = text[i]
        if c == "[":
            i += 1; arr = []; ws()
            if i < n and text[i] == "]": i += 1; return arr
            while True:
                arr.append(val()); ws()
                if i < n and text[i] == ",": i += 1; continue
                if i < n and text[i] == "]": i += 1; return arr
                raise ParseError(f"expected , or ] at line {text.count(chr(10), 0, i) + 1}")
        if c in "\"'":
            q = c; i += 1; s = []
            while True:
                if i >= n: raise ParseError("unterminated string")
                if text[i] == q:
                    if i + 1 < n and text[i + 1] == q: s.append(q); i += 2; continue
                    i += 1; return "".join(s)
                s.append(text[i]); i += 1
        m = re.compile(r"-?\d+(\.\d+)?([eE][-+]?\d+)?").match(text, i)
        if m:
            i = m.end(); return float(m.group()) if any(x in m.group() for x in ".eE") else int(m.group())
        for word, v in (("true", True), ("false", False)):
            if text.startswith(word, i) and not text[i + len(word):i + len(word) + 1].isalnum():
                i += len(word); return v
        raise ParseError(f"bad token {text[i:i+20]!r} at line {text.count(chr(10), 0, i) + 1}")
    v = val(); ws()
    if i != n: raise ParseError(f"trailing text at line {text.count(chr(10), 0, i) + 1}")
    return v

def pairs(lst):
    """[[k,v],...] -> dict, or None when not pairs."""
    if not isinstance(lst, list): return None
    d = {}
    for p in lst:
        if not (isinstance(p, list) and len(p) == 2 and isinstance(p[0], str)): return None
        if p[0] in d: return None
        d[p[0]] = p[1]
    return d

def walk_grids(v, found, where):
    if isinstance(v, str):
        if re.fullmatch(r"\d{8}", v.replace(" ", "")): found.append((v, where))
    elif isinstance(v, list):
        for x in v: walk_grids(x, found, where)

def grid_ok(g, world=None):
    world = world or WORLD
    g = g.replace(" ", "")
    return int(g[:4]) * 10 + 5 <= world and int(g[4:]) * 10 + 5 <= world

# ---------------------------------------------------------------- 1. CfgFunctions vs files
def cfgfunctions(cfg_path, base_dir_for_prefix):
    """Returns list of (tag, fnName, expected file path) and orphan files."""
    text, _ = strip_code(read(cfg_path), sqf=False)
    raw = read(cfg_path)
    # Work on raw text but use stripped braces for structure: tokenise class blocks.
    m = re.search(r"class\s+CfgFunctions\b", raw)
    if not m: return []
    # brace-match on stripped text from m.start()
    start = text.index("{", m.end())
    depth, j = 0, start
    while True:
        if text[j] == "{": depth += 1
        elif text[j] == "}":
            depth -= 1
            if depth == 0: break
        j += 1
    body = raw[start + 1:j]
    funcs = []
    # tag level
    for tm in re.finditer(r"class\s+(\w+)\s*\{", body):
        pass
    # simple recursive descent over the body
    tok = re.compile(r'class\s+(\w+)\s*(?::\s*\w+\s*)?\{|class\s+(\w+)\s*;|(\w+)\s*=\s*("(?:[^"]|"")*"|[^;]+);|\}')
    stack = []  # entries: dict(name, file, tag)
    pos = 0
    for t in tok.finditer(body):
        if t.group(1):
            stack.append({"name": t.group(1), "file": None, "tag": None, "fn": False})
        elif t.group(0) == "}":
            node = stack.pop()
            if len(stack) == 2 and node is not None:
                # function class: depth tag>category>function
                tagn, cat = stack[0], stack[1]
                tagname = tagn["tag"] or tagn["name"]
                if node["file"]:
                    path = node["file"]
                else:
                    folder = cat["file"] or f"functions\\{cat['name']}"
                    path = folder + "\\fn_" + node["name"] + ".sqf"
                funcs.append((tagname, node["name"], path))
        elif t.group(2):
            # class X; at function depth
            if len(stack) == 2:
                tagn, cat = stack[0], stack[1]
                folder = cat["file"] or f"functions\\{cat['name']}"
                funcs.append((tagn["tag"] or tagn["name"], t.group(2), folder + "\\fn_" + t.group(2) + ".sqf"))
        elif t.group(3):
            k, v = t.group(3), t.group(4).strip().strip('"')
            if stack:
                if k == "file": stack[-1]["file"] = v
                if k == "tag": stack[-1]["tag"] = v
    return funcs

def resolve(path, mission_dir=None):
    p = path.replace("/", "\\")
    if p.startswith("\\"): p = p[1:]
    parts = p.split("\\")
    if parts[0].lower() in ("rw_core", "rw_objects"):
        return os.path.join(ROOT, "addons", *parts)
    if mission_dir:
        return os.path.join(mission_dir, *parts)
    return None

def check_functions():
    mission = os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang")
    sources = [(os.path.join(ROOT, "addons", "rw_core", "config.cpp"), None),
               (os.path.join(ROOT, "addons", "rw_objects", "config.cpp"), None),
               (os.path.join(mission, "description.ext"), mission)]
    registered = set()
    names = {}
    for cfg, mdir in sources:
        funcs = cfgfunctions(cfg, mdir)
        if not funcs:
            out("WARN", "functions", f"{rel(cfg)}: no CfgFunctions entries found by the parser"); continue
        missing = []
        for tag, fn, path in funcs:
            full = resolve(path, mdir)
            key = f"{tag}_fnc_{fn}".lower()
            if key in names:
                out("FAIL", "functions", f"{tag}_fnc_{fn} registered twice ({names[key]} and {rel(cfg)})")
            names[key] = rel(cfg)
            if full is None or not os.path.isfile(full):
                missing.append(f"{tag}_fnc_{fn} -> {path}")
            else:
                registered.add(os.path.normcase(os.path.abspath(full)))
        if missing:
            for m in missing: out("FAIL", "functions", f"{rel(cfg)}: registered but no file: {m}")
        out("PASS" if not missing else "INFO", "functions", f"{rel(cfg)}: {len(funcs)} functions registered, {len(funcs)-len(missing)} files found")
    # orphan fn_*.sqf
    orphans = []
    for d in [os.path.join(ROOT, "addons"), mission]:
        for f in glob.glob(os.path.join(d, "**", "fn_*.sqf"), recursive=True):
            if os.path.normcase(os.path.abspath(f)) not in registered:
                orphans.append(rel(f))
    for o in orphans: out("WARN", "functions", f"fn_ file not registered in any CfgFunctions: {o}")
    if not orphans: out("PASS", "functions", "every fn_*.sqf file is registered")
    return names

# ---------------------------------------------------------------- 2. called functions exist
def check_calls(names):
    used = {}
    for f in glob.glob(os.path.join(ROOT, "addons", "**", "*.sqf"), recursive=True) + \
             glob.glob(os.path.join(ROOT, "missions", "**", "*.sqf"), recursive=True) + \
             glob.glob(os.path.join(ROOT, "addons", "**", "*.cpp"), recursive=True) + \
             glob.glob(os.path.join(ROOT, "missions", "**", "*.ext"), recursive=True) + \
             glob.glob(os.path.join(ROOT, "missions", "**", "*.sqm"), recursive=True):
        for i, l in enumerate(read(f).splitlines(), 1):
            for m in re.finditer(r"\b((?:RW|RWT|rw|rwt)_fnc_\w+)", l):
                used.setdefault(m.group(1).lower(), (rel(f), i, m.group(1)))
    bad = [(k, v) for k, v in used.items() if k not in names]
    for k, (f, i, orig) in sorted(bad, key=lambda x: x[1]):
        out("FAIL", "calls", f"{f}:{i} uses {orig}, which no CfgFunctions registers")
    if not bad: out("PASS", "calls", f"all {len(used)} RW/RWT function names used in scripts are registered")
    unused = sorted(k for k in names if k not in used)
    # functions only invoked via postInit/preInit or by config are fine; list as info
    if unused: out("INFO", "calls", f"{len(unused)} registered functions are never named in code (may be pre/postInit or event handlers): " + ", ".join(unused[:40]) + (" ..." if len(unused) > 40 else ""))

# ---------------------------------------------------------------- 3. bracket / string balance
def check_syntax():
    files = glob.glob(os.path.join(ROOT, "addons", "**", "*.sqf"), recursive=True) + \
            glob.glob(os.path.join(ROOT, "missions", "**", "*.sqf"), recursive=True)
    bad = 0
    for f in files:
        code, probs = strip_code(read(f), sqf=True)
        probs += bracket_problems(code)
        # double semicolon / stray patterns
        for i, l in enumerate(code.splitlines(), 1):
            if re.search(r";\s*;", l): probs.append((i, "double semicolon ';;'"))
            if re.search(r"\b(private|params)\s*\[\s*\]", l): pass
        for line, msg in probs:
            bad += 1; out("FAIL", "sqf-syntax", f"{rel(f)}:{line} {msg}")
    out("PASS" if not bad else "INFO", "sqf-syntax", f"{len(files)} SQF files scanned, {bad} problems")
    cfgs = [os.path.join(ROOT, "addons", "rw_core", "config.cpp"), os.path.join(ROOT, "addons", "rw_objects", "config.cpp"),
            os.path.join(ROOT, "addons", "rw_objects", "model.cfg"),
            os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang", "description.ext"),
            os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang", "mission.sqm"), os.path.join(ROOT, "mod.cpp")]
    for f in cfgs:
        if not os.path.isfile(f): continue
        code, probs = strip_code(read(f), sqf=False)
        probs += [p for p in bracket_problems(code) if True]
        for line, msg in probs: out("FAIL", "config-syntax", f"{rel(f)}:{line} {msg}")
        if not probs: out("PASS", "config-syntax", f"{rel(f)} brackets and quotes balance")

# ---------------------------------------------------------------- RW_2 version
def check_version():
    """mod.cpp's version and rwVersion in rw_core's CfgPatches (what the exports write) must be the same."""
    m = re.search(r'^\s*version\s*=\s*"([^"]*)"\s*;', read(os.path.join(ROOT, "mod.cpp")), re.M)
    c = re.search(r'^\s*rwVersion\s*=\s*"([^"]*)"\s*;', read(os.path.join(ROOT, "addons", "rw_core", "config.cpp")), re.M)
    if not m or not c:
        out("FAIL", "version", "version missing from " + ("mod.cpp" if not m else "addons/rw_core/config.cpp (rwVersion)"))
    elif m.group(1) != c.group(1):
        out("FAIL", "version", f"mod.cpp version {m.group(1)} differs from rw_core rwVersion {c.group(1)}")
    elif not re.fullmatch(r"\d+\.\d+\.\d+", m.group(1)):
        out("FAIL", "version", f"version {m.group(1)} is not in the form major.minor.patch")
    else:
        out("PASS", "version", f"mod.cpp and rw_core both say {m.group(1)}")

# ---------------------------------------------------------------- 4. macro argument counts
def split_args(s):
    """Split macro args on top-level commas. The Arma preprocessor ignores quotes, so quotes are not respected."""
    depth, cur, args = 0, [], []
    for ch in s:
        if ch == "(": depth += 1
        elif ch == ")": depth -= 1
        if ch == "," and depth == 0: args.append("".join(cur)); cur = []
        else: cur.append(ch)
    args.append("".join(cur))
    return args

def check_macros():
    for f in [os.path.join(ROOT, "addons", "rw_core", "config.cpp"), os.path.join(ROOT, "addons", "rw_objects", "config.cpp")]:
        raw = read(f)
        joined = re.sub(r"\\\r?\n", " ", raw)
        defs = {}
        for m in re.finditer(r"^\s*#define\s+(\w+)\(([^)]*)\)", joined, re.M):
            defs[m.group(1)] = len([a for a in m.group(2).split(",")])
        bad = 0; total = 0
        # find invocations: NAME( ... ) with balanced parens
        for name, argc in defs.items():
            for m in re.finditer(r"\b" + name + r"\(", joined):
                # skip the #define itself
                ls = joined.rfind("\n", 0, m.start()) + 1
                if joined[ls:m.start()].strip().startswith("#define") and joined[ls:m.start()].strip() == "#define": continue
                if re.match(r"\s*#define\s+" + name + r"\(", joined[ls:m.end()]): continue
                depth, j = 1, m.end()
                while j < len(joined) and depth:
                    if joined[j] == "(": depth += 1
                    elif joined[j] == ")": depth -= 1
                    j += 1
                args = split_args(joined[m.end():j - 1])
                total += 1
                if len(args) != argc:
                    bad += 1
                    lineno = raw.count("\n", 0, min(m.start(), len(raw))) + 1
                    out("FAIL", "macros", f"{rel(f)}: {name} called with {len(args)} args, expects {argc}: {joined[m.start():j][:160]}")
        out("PASS" if not bad else "INFO", "macros", f"{rel(f)}: {total} macro calls checked against {len(defs)} macro definitions, {bad} with wrong argument count")

# ---------------------------------------------------------------- 5. referenced files exist
def check_paths():
    files = glob.glob(os.path.join(ROOT, "addons", "**", "*.sqf"), recursive=True) + \
            glob.glob(os.path.join(ROOT, "addons", "**", "*.cpp"), recursive=True) + \
            glob.glob(os.path.join(ROOT, "addons", "**", "*.hpp"), recursive=True)
    missing = 0; seen = 0
    for f in files:
        for i, l in enumerate(read(f).splitlines(), 1):
            for m in re.finditer(r"\\?(rw_(?:core|objects)\\[\w\\.\-]+\.(?:sqf|paa|ogg|wss|p3d|hpp|jpg|rvmat|sqs|txt|html))", l, re.I):
                seen += 1
                p = resolve(m.group(1))
                if not os.path.isfile(p):
                    missing += 1; out("FAIL", "paths", f"{rel(f)}:{i} references missing file {m.group(1)}")
            for m in re.finditer(r'#include\s+"([^"]+)"', l):
                inc = m.group(1)
                cand = resolve(inc) if inc.lower().lstrip("\\").startswith("rw_") else os.path.join(os.path.dirname(f), inc)
                seen += 1
                if cand and not os.path.isfile(cand):
                    if not inc.lower().lstrip("\\").startswith(("a3\\", "x\\", "z\\", "\\a3", "\\x", "\\z")):
                        missing += 1; out("FAIL", "paths", f"{rel(f)}:{i} #include of missing file {inc}")
    out("PASS" if not missing else "INFO", "paths", f"{seen} in-mod file references checked, {missing} missing")
    for a in glob.glob(os.path.join(ROOT, "addons", "*", "")):
        if not os.path.isfile(os.path.join(a, "$PBOPREFIX$")): out("FAIL", "paths", f"{rel(a)} has no $PBOPREFIX$")

# ---------------------------------------------------------------- 5b. character face addons (TheDUDE's rtbf_campaign_*)
def check_faces():
    """Each rtbf_campaign_* face addon: prefix equals the folder name, brackets balance, every texture and material path
    in config.cpp and the .rvmat files exists, every $STR_ key is in stringtable.xml, every face its README lists is
    defined, and no face class is defined twice across the addons."""
    addons = sorted(glob.glob(os.path.join(ROOT, "addons", "rtbf_campaign_*", "")))
    classes = {}; refs = 0; bad = 0
    for a in addons:
        name = os.path.basename(os.path.normpath(a))
        pf = os.path.join(a, "$PBOPREFIX$")
        if os.path.isfile(pf) and read(pf).strip().lstrip("\\") != name:
            bad += 1; out("FAIL", "faces", f"{rel(pf)} is not '{name}'")
        cfg = os.path.join(a, "config.cpp")
        if not os.path.isfile(cfg):
            bad += 1; out("FAIL", "faces", f"{rel(a)} has no config.cpp"); continue
        text = read(cfg)
        code, probs = strip_code(text, sqf=False)
        for line, msg in probs + bracket_problems(code):
            bad += 1; out("FAIL", "faces", f"{rel(cfg)}:{line} {msg}")
        for m in re.finditer(r"class\s+(rtbf_cc_\w+)\s*:", text):
            c = m.group(1).lower()
            if c in classes:
                bad += 1; out("FAIL", "faces", f"face {m.group(1)} defined in both {classes[c]} and {name}")
            classes[c] = name
        for f in [cfg] + glob.glob(os.path.join(a, "**", "*.rvmat"), recursive=True):
            for m in re.finditer(r'"(\\?)(rtbf_campaign_\w+\\[^"]+)"', read(f)):
                refs += 1
                # A face rvmat path that starts with a backslash fails to load in game ("Cannot load texture", probe
                # probe_faces_ded1), although the same path works in config.cpp. Vanilla rvmats write a3\... too.
                path = m.group(2)
                if m.group(1) and f.endswith(".rvmat"):
                    bad += 1; out("FAIL", "faces", f"{rel(f)}: texture path \\{path} starts with a backslash; rvmat paths must not")
                if not os.path.isfile(os.path.join(ROOT, "addons", *path.split("\\"))):
                    bad += 1; out("FAIL", "faces", f"{rel(f)} references missing file {path}")
        st = os.path.join(a, "stringtable.xml")
        keys = set(k.lower() for k in re.findall(r'<Key ID="(\w+)"', read(st))) if os.path.isfile(st) else set()
        for k in set(re.findall(r'"\$(STR_\w+)"', text)):
            if k.lower() not in keys:
                bad += 1; out("FAIL", "faces", f"{rel(cfg)} uses {k}, which is not in stringtable.xml")
        rd = os.path.join(a, "README.txt")
        if os.path.isfile(rd):
            for c in re.findall(r"^\s*(?:Plain|Camo):\s*(\w+)", read(rd), re.M):
                if c.lower() not in classes or classes[c.lower()] != name:
                    bad += 1; out("FAIL", "faces", f"{rel(rd)} lists {c}, which {name}/config.cpp does not define")
    if addons:
        out("PASS" if not bad else "INFO", "faces",
            f"{len(addons)} face addons, {len(classes)} faces, {refs} texture and material paths checked, {bad} problems")

# ---------------------------------------------------------------- 6. handlers
def registered_types():
    types = {}
    for f in glob.glob(os.path.join(ROOT, "addons", "**", "*.sqf"), recursive=True):
        for m in re.finditer(r'\[\s*"(\w+)"\s*,\s*(\w+)\s*\]\s*call\s+RW_fnc_registerInstruction', read(f)):
            types[m.group(1)] = (m.group(2), rel(f))
    return types

# ---------------------------------------------------------------- 7. catalog + imports
REQUIRED_ENTRY = ["key", "title", "auto", "movable", "props", "checks"]

def check_catalog(types, names):
    p = os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang", "rwt", "catalog.txt")
    try:
        cat = parse_simple(read(p))
    except ParseError as e:
        out("FAIL", "catalog", f"catalog.txt does not parse: {e}"); return
    out("PASS", "catalog", "catalog.txt parses as simple array text")
    keys, ids, grids, ctypes = {}, {}, [], set()
    n = 0
    for ci, catg in enumerate(cat):
        if not (isinstance(catg, list) and len(catg) == 3 and isinstance(catg[0], str) and isinstance(catg[1], str) and isinstance(catg[2], list)):
            out("FAIL", "catalog", f"category {ci+1} is not [key, title, entries]"); continue
        for ei, e in enumerate(catg[2]):
            n += 1
            d = pairs(e)
            where = f"{catg[0]}#{ei+1}"
            if d is None:
                out("FAIL", "catalog", f"{where}: entry is not a list of unique [name, value] pairs"); continue
            k = d.get("key", where); where = k
            for r in (REQUIRED_ENTRY if "instruction" in d else ["key", "title", "checks"]):
                if r not in d: out("FAIL", "catalog", f"{where}: missing '{r}'")
            if ("instruction" in d) == ("module" in d):
                out("FAIL", "catalog", f"{where}: needs exactly one of 'instruction' or 'module'")
            if k in keys: out("FAIL", "catalog", f"duplicate key {k} (also in {keys[k]})")
            keys[k] = catg[0]
            for b in ("auto", "movable"):
                if b in d and not isinstance(d[b], bool): out("FAIL", "catalog", f"{where}: '{b}' is not true/false")
            if "checks" in d and not (isinstance(d["checks"], list) and all(isinstance(x, str) for x in d["checks"])):
                out("FAIL", "catalog", f"{where}: 'checks' is not a list of strings")
            propnames = []
            for pi, pr in enumerate(d.get("props", []) or []):
                ok = isinstance(pr, list) and len(pr) in (4, 5) and isinstance(pr[0], str) and isinstance(pr[1], str) \
                     and isinstance(pr[2], list) and len(pr[2]) == 2 and all(isinstance(x, (int, float)) for x in pr[2]) \
                     and isinstance(pr[3], (int, float)) and (len(pr) == 4 or isinstance(pr[4], str))
                if not ok: out("FAIL", "catalog", f"{where}: prop {pi+1} is not [name, class, [dx, dy], direction(, side)]: {json.dumps(pr)[:120]}")
                else: propnames.append(pr[0])
            if len(set(propnames)) != len(propnames): out("FAIL", "catalog", f"{where}: duplicate prop names")
            if "instruction" in d:
                ins = pairs(d["instruction"])
                if ins is None:
                    out("FAIL", "catalog", f"{where}: instruction is not unique [name, value] pairs"); continue
                t = ins.get("type")
                ctypes.add(t)
                if t not in types: out("FAIL", "catalog", f"{where}: instruction type '{t}' has no registered handler")
                if ins.get("id") != k: out("FAIL", "catalog", f"{where}: instruction id '{ins.get('id')}' differs from key")
                if ins.get("id") in ids: out("FAIL", "catalog", f"{where}: instruction id duplicated with {ids[ins.get('id')]}")
                ids[ins.get("id")] = k
                if not any(x in ins for x in ("grid", "startGrid", "sites")): out("WARN", "catalog", f"{where}: instruction has no 'grid'")
                walk_grids(d["instruction"], grids, where)
                # props referenced?
                flat = json.dumps(d["instruction"])
                for pn in propnames:
                    if f'"{pn}"' not in flat and pn not in flat:
                        out("WARN", "catalog", f"{where}: prop '{pn}' is never referenced by the instruction")
            if "module" in d and not isinstance(d["module"], str):
                out("FAIL", "catalog", f"{where}: 'module' is not a classname string")
    badg = [g for g in grids if not grid_ok(g[0])]
    for g, w in badg: out("FAIL", "catalog", f"{w}: grid {g} is outside the {WORLD} m map")
    out("PASS" if not badg else "INFO", "catalog", f"{n} entries, {len(ctypes)} instruction types, {len(grids)} grids checked against the {WORLD} m map")
    unc = sorted(set(types) - ctypes)
    if unc: out("INFO", "catalog", "registered types with no catalog entry: " + ", ".join(unc))
    # module classes exist in config
    cfg = read(os.path.join(ROOT, "addons", "rw_core", "config.cpp"))
    sqm = read(os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang", "mission.sqm"))
    for catg in cat:
        for e in catg[2]:
            d = pairs(e) or {}
            mod = d.get("module")
            if isinstance(mod, str):
                if not re.search(r"class\s+" + re.escape(mod) + r"\b", cfg): out("FAIL", "catalog", f"{d.get('key')}: module class {mod} not defined in rw_core config")
                if f'"{mod}"' not in sqm: out("FAIL", "catalog", f"{d.get('key')}: module {mod} not placed in mission.sqm")
    return cat

def harness_anchor(d):
    # The grid the E2E harness visits: "grid", else "startGrid", else the first of "sites" (a grid or [grid, dir, class]).
    for k in ("grid", "startGrid", "sites"):
        v = d.get(k)
        if k == "sites" and isinstance(v, list) and v: v = v[0]
        if isinstance(v, list) and v: v = v[0]
        if isinstance(v, str) and v: return v
    return None

def check_harness_import(f):
    # What tools/test-run.ps1 -Mode import needs on top of the normal import checks.
    try:
        top = pairs(parse_simple(read(f)))
    except ParseError:
        return
    if top is None: return
    hdr = pairs(top.get("header", [])) or {}
    cid = hdr.get("campaignId")
    if not isinstance(cid, str) or not cid or '"' in cid or "\n" in cid:
        out("FAIL", "harness", f"{rel(f)}: header campaignId must be a non-empty string without quotes or newlines")
    if hdr.get("map") not in WORLD_SIZES:
        out("WARN", "harness", f"{rel(f)}: header map {hdr.get('map')!r} has no map index in examples/, so its grids were checked against the {WORLD} m Tien Giang size")
    elif hdr.get("map") != "rtbf_tien_giang":
        out("INFO", "harness", f"{rel(f)}: header map is {hdr.get('map')}; test-run.ps1 runs it there (its mod must be in the preset)")
    if not isinstance(hdr.get("cycle"), (int, float)):
        out("FAIL", "harness", f"{rel(f)}: header cycle is missing or not a number")
    n = 0
    for ii, ins in enumerate(top.get("instructions", [])):
        d = pairs(ins) or {}
        i = d.get("id")
        if not isinstance(i, str) or not i or re.search(r"\s", i):
            out("FAIL", "harness", f"{rel(f)}: instruction {ii+1} id {i!r} is empty or contains whitespace"); continue
        g = harness_anchor(d)
        if g is None or not re.fullmatch(r"\d{8}", g.replace(" ", "")):
            out("WARN", "harness", f"{rel(f)}: {i} has no 8-digit grid, startGrid or sites; the run will SKIP it")
        n += 1
    out("INFO", "harness", f"{rel(f)}: {n} instructions to visit, about {3 + round(n * 25 / 60, 1)} min in game")

def check_imports(types, files=None):
    if files is None:
        files = glob.glob(os.path.join(ROOT, "examples", "*.txt")) + [os.path.join(ROOT, "missions", "RW_Test.rtbf_tien_giang", "rw_import.txt")]
    for f in files:
        try:
            v = parse_simple(read(f))
        except ParseError as e:
            out("FAIL", "imports", f"{rel(f)} does not parse: {e}"); continue
        top = pairs(v)
        if top is None:
            out("FAIL", "imports", f"{rel(f)}: top level is not [name, value] pairs"); continue
        hdr = pairs(top.get("header", []))
        if hdr is None or hdr.get("type") != "import":
            out("FAIL", "imports", f"{rel(f)}: header missing or type is not 'import'")
        bad = 0; ids = set(); grids = []
        for ii, ins in enumerate(top.get("instructions", [])):
            d = pairs(ins)
            if d is None: out("FAIL", "imports", f"{rel(f)}: instruction {ii+1} is not unique pairs"); bad += 1; continue
            t = d.get("type")
            if t not in types: out("FAIL", "imports", f"{rel(f)}: instruction {d.get('id', ii+1)} type '{t}' has no handler"); bad += 1
            if d.get("id") in ids: out("FAIL", "imports", f"{rel(f)}: duplicate id {d.get('id')}"); bad += 1
            ids.add(d.get("id"))
            walk_grids(ins, grids, d.get("id"))
        # Grids are checked against the header map's size when examples/ has its index, else Tien Giang's.
        world = WORLD_SIZES.get((hdr or {}).get("map"), WORLD)
        for g, w in grids:
            if not grid_ok(g, world): out("FAIL", "imports", f"{rel(f)}: {w} grid {g} outside the {world} m map"); bad += 1
        if not bad: out("PASS", "imports", f"{rel(f)}: parses, {len(ids)} instructions, all types handled")

# ---------------------------------------------------------------- run
if IMPORT_FILE:
    if not os.path.isfile(IMPORT_FILE):
        sys.exit(f"Import file not found: {IMPORT_FILE}")
    check_imports(registered_types(), [IMPORT_FILE])
    check_harness_import(IMPORT_FILE)
    order = {"FAIL": 0, "WARN": 1, "INFO": 2, "PASS": 3}
    for lvl, chk, msg in sorted(results, key=lambda r: order[r[0]]):
        print(f"{lvl:4} [{chk}] {msg}")
    print(f"\nTOTAL: {sum(1 for r in results if r[0]=='FAIL')} FAIL, {sum(1 for r in results if r[0]=='WARN')} WARN")
    sys.exit(1 if any(r[0] == "FAIL" for r in results) else 0)

names = check_functions()
check_calls(names)
check_syntax()
check_version()
check_macros()
check_paths()
check_faces()
types = registered_types()
out("INFO", "handlers", f"{len(types)} instruction types registered: " + ", ".join(sorted(types)))
for t, (fn, f) in types.items():
    if fn.lower() not in names: out("FAIL", "handlers", f"type {t} handler {fn} ({f}) is not a registered function")
check_catalog(types, names)
check_imports(types)

order = {"FAIL": 0, "WARN": 1, "INFO": 2, "PASS": 3}
for lvl, chk, msg in sorted(results, key=lambda r: order[r[0]]):
    print(f"{lvl:4} [{chk}] {msg}")
print(f"\nTOTAL: {sum(1 for r in results if r[0]=='FAIL')} FAIL, {sum(1 for r in results if r[0]=='WARN')} WARN")
sys.exit(1 if any(r[0] == "FAIL" for r in results) else 0)

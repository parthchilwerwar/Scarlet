#!/usr/bin/env python3
"""What Scarlet says, for those who translate it.

    python3 tools/words.py                    writes words/template.txt from the source
    python3 tools/words.py words/zh.txt       says what is missing in that file, what is no longer there, and which lines can't be used

It needs nothing but Python 3. A sentence with something of the person's in it has a hole there: `{}`.
"""
import os
import re
import sys

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# What comes to the screen, in the order of the template: a name for the part, and its files.
PARTS = [
    ("The window, its tabs and the bar at the foot", "draw/window draw/kit app/state app/on app/speech app/files project/disk draw/over draw/files"),
    ("Text, finding and replacing", "draw/editor draw/basics draw/swap app/basics app/swap project/swap"),
    ("Lists of files, commands and names", "draw/pick draw/names app/pick app/names"),
    ("Language servers", "draw/serve app/serve app/checks project/serve project/symbols project/mending project/lsp"),
    ("The letters of a file", "draw/coding app/coding"),
    ("Files that aren't text", "draw/sight app/sight app/bytes draw/bytes app/prose draw/prose sight_worker sight_child sight/kinds sight/picture sight/icon sight/talk"),
    ("Git", "draw/git draw/branches draw/title app/git app/branches app/title project/git project/branches"),
    ("Terminals", "draw/shells app/shells"),
    ("The agent", "draw/agent draw/agents draw/conceal app/chat app/agents app/conceal app/mentions app/shared agent/talk agent/steps agent/looks agent/filled agent/wire app/moves app/notice"),
    ("What the agent asks and proposes", "draw/pleas draw/review draw/remarks draw/proof app/pleas app/review app/remarks app/runs app/proof app/lore app/decisions agent/risk"),
    ("Helpers and checks", "draw/team draw/crew app/team app/crew agent/helper"),
    ("Messages that wait, and commands with a /", "draw/queue app/queue app/slash app/deeds"),
    ("Speaking", "draw/ear app/ear"),
    ("The way back", "draw/back app/back project/back"),
    ("What the model reads", "draw/room draw/budget app/room app/budget app/shorter agent/summary"),
    ("Other agents on this computer", "draw/guest app/guest project/guests project/acp"),
    ("Settings", "draw/settings draw/tools draw/keys app/settings app/tools app/keys agent/providers agent/service project/words"),
    ("The bar at the top of a Mac's screen", "app/mac"),
    ("Everything else", ""),
]
# These show nothing, or only what was made up for a picture, or what is code and the output of programs.
SILENT = "app/pretend_scenes app/pretend app/pretend_hands app/scenes app/team_scenes app/room_scenes app/guest_view app/output app/packs draw/flow"
# The layers below say most of their words to models, servers and other programs. Of these files only these functions say something to the person.
ONLY = {
    "app/mac": "BAR",
    "agent/filled": "Sort.name shares_of", "agent/helper": "help helper_name", "agent/looks": "look", "agent/providers": "MAKERS", "agent/risk": "weigh",
    "agent/service": "Service.called", "agent/steps": "Step.refuse short_name Refusal.words Want.doing place_words", "agent/summary": "SUMMARY_NAME",
    "agent/talk": "how_to_get Trouble.words", "agent/wire": "laid_out Reader.end", "project/acp": "*", "project/back": "*", "project/disk": "*",
    "project/branches": "BARE run_git_long STOPPED act_far commits in_the_way no_entry", "project/git": "signs_of state_in act ask_git",
    "project/guests": "guest_program", "project/lsp": "Client.take Client.wonder Client.tick Client.hear Client.answered", "project/mending": "*",
    "sight/kinds": "Kind.name", "project/serve": "command_for last_words hand", "project/swap": "*", "project/symbols": "*", "project/words": "tongue_from",
}
# What is said to the agent and not to the person, in functions that say something to both.
TO_THE_AGENT = re.compile(r"""^(Refused\b|Proposed\.\ |Not\ done:\ (this\ agent|what\ the|you\ may|one\ request)|Your\ (text\ is\ no\ longer|(\{\}\ )?proposed|proposals)|The\ person\b|They\ typed|Edits\ of\ the\ person
|Fix\ (this\ bug|these\ bugs)\.|Explain\ (what|this\ project:)|Do\ it:|I\ have\ |If\ (it|one)\ is\ a\ question|on\ \{\}|The\ check\ (had\ )?said|Exit\ code|It\ was\ ended\ by\ signal|It\ hadn't\ ended
|It\ was\ stopped\ after|Not\ run:\ the\ person|what\ it\ printed|The\ new\ file\ is|The\ file\ (has\ \{\}\ lines|was\ written)|These\ are\ the\ first|There\ are\ (no\ files|more\.)|Nothing\ found\.$
|(There\ is\ no\ tool|A\ new\ file\ is\ made)|Scarlet\ (reads|writes)\ files\ of|No\ language\ server\ has|No\ problems\ are|Only\ open\ files|Scarlet\ has\ no\ language\ server|Language\ servers\ looked\ at\ your
|The\ language\ server|There\ is\ no\ language\ server\ for\ \{\}\ on|And\ since\ then|accepted:|\{\}:\ (a\ change|\{\},\ line|the\ new\ file|to\ (delete|rename))|Not\ as\ you\ last|Not\ saved\ to\ the\ disk
|Don't\ propose\ again|-\ |a\ (checker|writer\ of)|The\ answer\ “|All\ (of\ its\ name|that\ is\ said)|not\ in\ \{\}\ but|Lines?\ \{\}.*which\ the\ person|Change\ lines?\ \{\}\ |It\ carries|look\ \{\}
|The\ rest\ of\ this|rejected:|no\ longer\ there,|\{\}(Your\ proposals|Only\ open|The\ language\ server|\ A\ new\ file\ is)|\{\}:\{\}:|This\ file\ was\ not\ made|The\ model\ had(?!:)|No\ problems)|The\ check\ had\ said|as\ you\ propose\ it$|which\ (would\ go|may\ be\ gone)$|Check\ (it\ )?with\ run_command""", re.X)
# Names of programs, files and settings, and what is typed: they are the same in every language.
NAMES = re.compile(r"""^(Scarlet|Claude|Claude\ Code|English|LF|CRLF|Aa|ab|own|scarlet\ 1|SCARLET_\w+|(npm|sudo|winget|rustup|go|cargo|pip)\ .*|my-agent.*|[A-Z_]+=.*|low|medium|high|\{\}\ [KM]B|[{}]*\ ?ms.*
|OpenAI|Gemini|OpenRouter|DeepSeek|Mistral|Groq|xAI|Ollama|LM\ Studio|HEAD|rev-list|\.\w+|\w+\.(com|ai)|/\w+(/\w+)*|refs/.*|guest:.*|step_.*|merge\..*|[a-z]+[A-Z]\w*|[A-Z][a-zA-Z]+=1|[a-z]+_[a-z_]+|own\ .*|edge-\w+|guest\ .*|run\ \{\}|\{\}\.back|\d\.\d\ beta|\$.*|\{\}%.*in$|[a-z]+)$""", re.X)
# These words of one piece and without a capital are shown.
SMALL = set("""new deleted conflict changed file open stop send sure likely maybe done stopped code line banner module type function field constant variable name pinned place folder copied""".split()) - {"banner"}
# They say how much or how long it is, and come out in too many ways.
UNITS = set("short money took_words tokens_said many_tokens thousands size_words ms".split())

# The reading of the source

class Said:
    """A text in the source: its pieces, and where it stands."""
    def __init__(self, parts, at, line):
        self.parts, self.at, self.line = parts, at, line

def text_at(src, i):
    """The text that begins with the quote at `i`, and where it ends."""
    parts, now, k = [], "", i + 1
    while src[k] != '"':
        c = src[k]
        if c == "\\":
            e = src[k + 1]
            if e == "u":
                z = src.index("}", k)
                now += chr(int(src[k + 3:z], 16))
                k = z + 1
                continue
            now += {"n": "\n", "t": "\t", "r": "\r", "0": "\0"}.get(e, e)
            k += 2
        elif c == "$" and src[k + 1] == "$":
            now += "$"
            k += 2
        elif c == "$" and src[k + 1] == "{":
            z = end_of(src, k + 1)
            parts += [now, ("code", src[k + 2:z])]
            now, k = "", z + 1
        elif c == "$" and re.match(r"[A-Za-z_]", src[k + 1]):
            m = re.match(r"\w+", src[k + 1:])
            parts += [now, ("code", m.group(0))]
            now, k = "", k + 1 + m.end()
        else:
            now += c
            k += 1
    return parts + [now], k + 1

def end_of(src, i):
    """Where the bracket closes that opens at `i`."""
    deep, k = 0, i
    while True:
        k2 = skip(src, k)
        if k2 != k:
            k = k2
            continue
        if src[k] in "([{":
            deep += 1
        elif src[k] in ")]}":
            deep -= 1
            if deep == 0:
                return k
        k += 1

def skip(src, k):
    """Behind a text, a letter or a remark that begins at `k`; or `k`."""
    if src[k] == '"':
        return text_at(src, k)[1]
    if src.startswith("//", k):
        z = src.find("\n", k)
        return len(src) if z < 0 else z
    if src[k] == "'":
        m = re.match(r"'(\\.[^']*|[^'\\])'", src[k:k + 14])
        if m:
            return k + m.end()
    return k

# Which texts are words for a person

KEYS = r"(row|col|stack|rect|spacer|child|image|text_box|field|text_field|button_box|key|row_ix|gap|divider|float|behind|blank_key)"
# What is given to these is compared, searched for, or a name that only the program knows.
DEAF = set("""starts_with ends_with contains contains_str split split_once replace find find_from find_last strip_prefix strip_suffix trim_start_matches matches_at get get_view_str
get_cloned_str insert remove remove_str join in_dir eprintln println print env var push_arg arg args parse panic assert lower open exists read list stat run spawn from_str splits rsplit
by_name lang_of is_tongue command_word text_from call notify tagged expect has""".split())

def texts_in(src, base=0, whole=None):
    """Every text that stands by itself in this code, with what is around it."""
    whole = src if whole is None else whole
    out, stack, k = [], [], 0
    while k < len(src):
        if src[k] == '"':
            parts, z = text_at(src, k)
            out.append((parts, k, z, list(stack)))
            k = z
            continue
        k2 = skip(src, k)
        if k2 != k:
            k = k2
            continue
        if src[k] in "([{":
            stack.append((src[k], k))
        elif src[k] in ")]}":
            if stack:
                stack.pop()
        k += 1
    return out

def is_key(src, k, z, stack):
    """Whether the text from `k` to `z` is no sentence but a name for the program."""
    before, after = src[max(0, k - 160):k], src[z:z + 60]
    if re.search(r"(==|!=|\bis|\bcase)\s*$", before) or re.match(r"\s*(==|!=)", after):
        return True
    if re.match(r'\s*(\|\s*"[^"]*"\s*)*(\|\s*[\w.]+(\([^)]*\))?\s*)*(if [^=]*?)?=>', after):
        return True
    if re.search(r"look, $", before) and not re.search(r"(named|called_out|also)\(mut v, look, $", before):
        return True
    if re.search(r"(?<!tip\()mut v, $", before) or re.search(r"\.\w*ix\($", before):
        return True
    if re.search(r"behind\([^()]*$", before):
        return True
    if stack:
        kind, at = stack[-1]
        if kind == "(":
            name = re.search(r"([\w]+)\($", src[max(0, at - 40):at + 1])
            if name and name.group(1) in DEAF:
                return True
            if name and re.fullmatch(KEYS, name.group(1)) and src[at + 1:k].strip() == "":
                return True
    return False

# What a text can say

# These are put together from parts that are looked up one by one: what stands between them.
PARTED = {
    "State.sizes": r"^To \{\}: |, | · ", "State.size_words": r", | · ", "State.waiting": r" · ", "facts_of": r", ",
    "State.proof_now": r"\. (?=.)|, (?!but |for |and not)", "State.guest_proof": r"\. (?=.)|, (?=you said)",
}
# What these say in the sentences of others.
FORMS = {
    "lines_words": ["", " {}"],
    "runs_where": ["", ", in {}", ", not in {} but in {}"],
    "how": ["exit code {}", "ended by a signal", "stopped, for it took too long", "stopped before its end"],
    "counted_faults": ["none", "1 error", "{} errors", "1 warning", "{} warnings"] + [f"{a}, {b}" for a in ("1 error", "{} errors") for b in ("1 warning", "{} warnings")],
}
# What comes from elsewhere: the numbers at the foot of a narrow panel, and how Git says when something was.
MORE = {
    "app/conceal": [w + " " + n for w, all in (("Read", ("1 file", "{} files")), ("Searched", ("once", "twice", "{} times")), ("Listed", ("1 folder", "{} folders")), ("Looked up", ("1 thing", "{} things")), ("Thought", ("once", "twice", "{} times"))) for n in all],
    "app/chat": ["about {}", "To {}: {}"],
    "app/decisions": ["You {}. It goes on"] + [w + " " + n for w in ("accepted", "rejected", "lost") for n in ("1 change", "{} changes", "{}")] + ["took back 1 file", "took back {} files"],
    "app/branches": ["{} %ss ago" % x for x in "second minute hour day week month year".split()] + ["yesterday", "1 year ago", "1 year, 1 month ago", "1 year, {} months ago", "{} years, 1 month ago", "{} years, {} months ago"],
}

MOST = 400

def sayings(parts, env):
    """Every way the text can come out, each with what was decided for it; and the texts that are looked up by themselves."""
    out, apart = [(env, "")], []
    for p in parts:
        ways = [({}, p)] if isinstance(p, str) else None
        fresh = []
        for (e, t) in out:
            for (e2, t2) in ([(e, p)] if ways else ways_of(p[1], e, apart)):
                fresh.append((e2, t + t2))
        out = fresh[:MOST]
    return out, apart

def ways_of(code, env, apart):
    """What a hole can say: the words of each of its branches, or a hole."""
    code = code.strip()
    if code.startswith("if "):
        return branches(code, env, apart)
    if code.startswith("match "):
        at = open_at(code, 6)
        out = []
        for (_, value) in arms(code[at + 1:end_of(code, at)]):
            out += ways_of(value, env, apart)
        return out or [(env, "{}")]
    if code.startswith('"'):
        parts, z = text_at(code, 0)
        if z == len(code):
            out, more = sayings(parts, env)
            apart += more
            return out
    if re.fullmatch(r"\w+", code):
        if code in FORMS and code == "how":
            return [(env, w) for w in FORMS[code]] if HERE[2] == "app/proof" else [(env, "{}")]
        at = let_of(code)
        ways = ways_of(at, env, []) if at else []
        # Whole sentences and names of files stay by themselves.
        alone_ = any(w and (len(LETTER.findall(w)) < 3 or re.search(r"[.!?] ?$", w) or re.search(r"[.-]", w) and " " not in w) for (_, w) in ways)
        return ways if 0 < len(ways) <= 12 and not alone_ else [(env, "{}")]
    m = re.fullmatch(r"(?:[\w.\[\]]+\.)?(\w+)\([^{}]*\)", code)
    if m and m.group(1) in FORMS:
        return [(env, w) for w in FORMS[m.group(1)]]
    if m and m.group(1) in SHORT_ONES and m.group(1) not in UNITS:
        name, body, here = m.group(1), SHORT_ONES.pop(m.group(1)), HERE[:]
        HERE[:] = ["", 0, here[2]]
        ways = [(env, w) for (_, w) in ways_of(body, {}, [])]
        SHORT_ONES[name], HERE[:] = body, here
        if any(len(LETTER.findall(w)) > 2 for (_, w) in ways):
            return ways
    m = re.match(r'(agent\.)?count_of\((.*), "([^"$]*)"\)$', code, re.S)
    if m:
        what = m.group(2)
        if re.search(r"\b1\b", what) is None:
            one = f"{what.strip()} == 1"
            known = env.get(one)
            return [(dict(env, **{one: b}), f"1 {m.group(3)}" if b else "{} " + m.group(3) + "s") for b in ([True, False] if known is None else [known])]
    apart += alone(code)
    return [(env, "{}")]

# The source that is being read, where in it, and its name.
HERE = ["", 0, ""]

def let_of(name):
    """What a name stands for, when it was given a text, or one of several, in the same function before."""
    src, k, _ = HERE
    begin = max((m.start() for m in re.finditer(r"^(?:pub |priv |effect )*fn ", src[:k], re.M)), default=0)
    found = list(re.finditer(rf"\blet {name}(?:: str)? = (?=if |match |\")", src[begin:k]))
    if len(found) != 1 or re.search(rf"\b{name} = |\b{name}\.push", src[begin:k][found[0].end():]):
        return ""
    a = begin + found[0].end()
    if src[a] == '"':
        return src[a:text_at(src, a)[1]]
    z = end_of(src, open_at(src, a + 3)) + 1
    while src.startswith(" else ", z):
        z = end_of(src, open_at(src, z)) + 1
    return src[a:z]

def alone(code):
    """The texts in this code that are sentences by themselves. That of `count_of` is one with its number."""
    out = []
    for (parts, k, z, stack) in texts_in(code):
        if is_key(code, k, z, stack):
            continue
        at = stack[-1][1] if stack else 0
        m = re.search(r"count_of$", code[max(0, at - 20):at])
        out.append((["", ("code", f"count_of(n, {code[k:z]})"), ""] if m else parts, k))
    return out

def open_at(code, i):
    """The first brace behind `i` that is no closure in a call."""
    k, deep = i, 0
    while True:
        k2 = skip(code, k)
        if k2 != k:
            k = k2
            continue
        if code[k] in "([":
            deep += 1
        elif code[k] in ")]":
            deep -= 1
        elif code[k] == "{" and deep == 0:
            return k
        k += 1

def branches(code, env, apart):
    at = open_at(code, 3)
    cond, z = code[3:at].strip(), end_of(code, at)
    rest = code[z + 1:].strip()
    out = []
    for (e, yes) in decided(cond, env):
        if yes:
            out += ways_of(code[at + 1:z], e, apart)
        elif rest.startswith("else"):
            other = rest[4:].strip()
            out += ways_of(other if other.startswith("if ") else other[1:end_of(other, 0)], e, apart)
    return out

def decided(cond, env):
    """Each way in which the parts of a condition can be, and whether it holds then. What was decided in this sentence before stays so."""
    parts = re.split(r" (&&|\|\|) ", cond)
    if len(parts) > 7 or "(" in cond and re.search(r"\([^()]* (&&|\|\|) ", cond):
        parts = [cond]
    atoms = []
    for p in parts[::2]:
        p, no = p.strip(), False
        m = re.fullmatch(r"(.*) != (.*)", p)
        if m:
            p, no = f"{m.group(1)} == {m.group(2)}", True
        elif p.startswith("!"):
            p, no = p[1:], True
        atoms.append((p, no))
    out = []
    def go(i, e, holds):
        if i == len(atoms):
            # "and" binds closer than "or".
            total, now = False, holds[0]
            for (op, h) in zip(parts[1::2], holds[1:]):
                if op == "&&":
                    now = now and h
                else:
                    total, now = total or now, h
            out.append((e, total or now))
            return
        (p, no) = atoms[i]
        for v in ([e[p]] if p in e else [True, False]):
            go(i + 1, dict(e, **{p: v}), holds + [v != no])
    go(0, env, [])
    return out

def arms(code):
    """The arms of a match: what is asked for, and what comes of it."""
    out, k, from_, deep = [], 0, 0, 0
    what = None
    while k <= len(code):
        if k < len(code):
            k2 = skip(code, k)
            if k2 != k:
                k = k2
                continue
        c = code[k] if k < len(code) else "\n"
        if c in "([{":
            deep += 1
        elif c in ")]}":
            deep -= 1
        elif deep == 0 and what is None and code.startswith("=>", k):
            what, from_ = code[from_:k].strip(), k + 2
            k += 2
            continue
        elif deep == 0 and what is not None and c in ",\n" and code[from_:k].strip():
            out.append((what, code[from_:k].strip()))
            what, from_ = None, k + 1
        k += 1
    return out

# Whole sentences

LETTER = re.compile(r"[A-Za-zÀ-ɏ]")

def pieces(words):
    """A text that is put together from whole sentences is looked up sentence by sentence, so what stands between two of them is none."""
    for line in words.split("\n"):
        now = []
        # What is put before the first sentence, and behind the last one.
        line = re.sub(r"(?<=[.?!])(\{\})+$|^(\{\})+(?=[A-Z][a-z]* )", "", line.strip())
        for s in re.split(r"(?<=[.?!]) (?=[A-Z{“])", line):
            m = re.match(r"\{\} (?=[A-Z])", s)
            if m and not re.match(r"\{\} (?=[A-Z]+\b)", s):
                if now:
                    yield " ".join(now)
                now = []
                s = s[3:]
            if s.strip(" .") == "{}":
                if now:
                    yield " ".join(now)
                now = []
                continue
            now.append(s)
        if now:
            yield " ".join(now)

def is_sentence(w, part):
    bare = w.replace("{}", "")
    if len(LETTER.findall(bare)) < 2 or re.search(r"[\x00-\x1f]", w) or TO_THE_AGENT.search(w):
        return False
    if NAMES.match(w):
        return w in SMALL or (part.startswith("draw/") and bool(re.match(r"[a-z]+$", w)) and w in SMALL)
    # Two parts of a sentence that never come together.
    if re.search(r"^(Nothing is changed yet|As last fetched):$|  \w|\band \.| \.$|: ,|[a-z]\d| ,", w):
        return False
    if re.search(r"^[\w./{}:-]+\.(txt|json|md|exe|ttf|toml|yml|yaml|cmd|bat|sh|png|log)$|^https?://|^--|^[\w.-]+/[\w./{}-]+$|[{]\"|</?\w", w):
        return False
    return True

def too_bare(w):
    """Whether the program would refuse this as a pattern."""
    if "{}" not in w:
        return False
    bare = w.replace("{}", "")
    return len(bare) < 3 or len(LETTER.findall(bare)) < 2 or "{}{}" in w

def tidy(s):
    """A sentence without what is put before or behind it, and keys by what they are pressed with."""
    s = re.sub(r"^[ ,·:\[]+|[ ,·]+$", "", s)
    # Something more may follow: that is a sentence, or a part, of its own.
    s = re.sub(r"(?<=[\w.?!”])\{\}$", "", s)
    m = re.match(r"((?:(?:Ctrl|Shift|Alt)\+)+)[^ +]+$", s)
    return m.group(1) + "{}" if m else s

def function_at(src, k, fns):
    name = ""
    for (at, n) in fns:
        if at > k:
            break
        name = n
    return name

def said_in(path):
    """What this file says, in its order."""
    part = os.path.relpath(path, HOME)[:-6].replace(os.sep, "/")
    src = open(path, encoding="utf-8").read()
    only = ONLY.get(part, "" if part.startswith(("agent/", "project/")) else "*").split()
    fns = [(m.start(), m.group(1) or m.group(2)) for m in re.finditer(r"^(?:pub |priv |effect )*(?:fn ([\w.]+)|const (\w+))", src, re.M)]
    out = []
    todo = alone(src)
    while todo:
        parts, k = todo.pop(0)
        here = function_at(src, k, fns)
        if "*" not in only and here not in only:
            continue
        HERE[:] = [src, k, part]
        ways, apart = sayings(parts, {})
        todo = [(a, k) for (a, _) in apart] + todo
        for (_, w) in ways:
            for x in re.split(PARTED[here], w) if here in PARTED else [w]:
                for s in pieces(x):
                    s = tidy(s)
                    if s and is_sentence(s, part) and not too_bare(s):
                        out.append((s, src.count("\n", 0, k) + 1))
    return out + [(w, 0) for w in MORE.get(part, [])]

SHORT_ONES = {}

def everything():
    """Each sentence once, under the first part that says it."""
    files = {}
    for d in ("draw", "app", "agent", "project", "sight", ""):
        for f in sorted(os.listdir(os.path.join(HOME, d))):
            # Of the files at the top only those of `sight` say something.
            if f.endswith(".blood") and not f.endswith("_tests.blood") and (d or f.startswith("sight_")):
                name = f"{d}/{f[:-6]}" if d else f[:-6]
                if name not in SILENT.split():
                    files[name] = os.path.join(HOME, d, f)
    # Functions of one line, whose words stand in the sentences of others.
    names = []
    for path in files.values():
        src = open(path, encoding="utf-8").read()
        names += re.findall(r"^(?:pub |priv )*fn (?:\w+\.)?(\w+)\(", src, re.M)
        SHORT_ONES.update(re.findall(r"^(?:pub |priv )*fn (?:\w+\.)?(\w+)\([^{}]*\) -> str \{ (.*) \}$", src, re.M))
    for n in [n for n in SHORT_ONES if names.count(n) > 1]:
        del SHORT_ONES[n]
    seen, out = set(), []
    for (title, names) in PARTS:
        names = names.split() or [n for n in files if n.startswith(("draw/", "app/"))]
        all_ = []
        for n in names:
            if n in files:
                for (w, line) in said_in(files.pop(n)):
                    if w not in seen:
                        seen.add(w)
                        all_.append((w, n, line))
        out.append((title, all_))
    return out

# The file of a language

HEAD = """# Scarlet: words for LANGUAGE. Left are the English words, right belong yours: Save = 保存
# name: LANGUAGE
# Lines without words on the right stay English, and so does everything that isn't in here. Lines with # in front are not read.
# {} is something that Scarlet puts in, as the name of a file. With several of them {1}, {2} give them another order: {1} of {2} = {2} 中的 {1}
# What stands between “ and ” is a button or a command: call it as you did in its own line. Keep file names, commands and SUCH_NAMES as they are.
# A = inside of the words is written \\=. Made by tools/words.py, which also says what is missing in your file:
#     python3 tools/words.py words/YOURS.txt
"""

def escaped(w):
    return w.replace("=", "\\=")

def template():
    out = [HEAD]
    for (title, all_) in everything():
        if all_:
            out.append(f"\n# {title}\n")
            out += [f"{escaped(w)} = \n" for (w, _, _) in all_]
    return "".join(out)

UNSEEN = re.compile("[\x00-\x1f\x7f-\x9f\u2028-\u202e\u2060-\u206f\ue000-\uf8ff\ufff0-\ufffb\ufeff\U000e0000-\U0010ffff]")

def holes(w):
    """The holes of a text by their numbers, as the program counts them."""
    n, out = 0, []
    for x in re.findall(r"\{(\d{0,2})\}", w):
        if x == "":
            n += 1
        out.append(int(x) if x else n)
    return out

def wrong(ours, theirs):
    """Why the program would not take this line, or ""."""
    if UNSEEN.search(theirs):
        return "it has letters that nobody can see, or that turn the others round"
    a, b = holes(ours), holes(theirs)
    if len(ours.encode()) > 1_000 or len(theirs.encode()) > 2_000 or max(len(a), len(b)) > 11:
        return "it is too long"
    if re.search(r"\}\{", ours):
        return "two holes stand side by side"
    if len(set(a)) < len(a):
        return "a hole has the same number as another one"
    if set(b) - set(a):
        return "there is a hole on the right that isn't on the left"
    if set(a) - set(b):
        return "a hole is missing on the right"
    if a and too_bare(re.sub(r"\{\d+\}", "{}", ours)):
        return "there is too little around its holes"
    return ""

def look_at(path):
    """What is missing in the file of a language, what isn't said any more, and which lines can't be used."""
    try:
        raw = open(path, "rb").read()
        lines = raw.decode("utf-8-sig").split("\n")
    except (OSError, UnicodeDecodeError) as e:
        sys.exit(f"{path} can't be read as UTF-8: {e}")
    there, bad, name = {}, [], False
    for n, l in enumerate(lines, 1):
        l = l.strip()
        if l.startswith("#"):
            name = name or re.match(r"#\s*name:\s*\S", l)
            continue
        if not l or l.endswith(" ="):
            continue
        if " = " not in l:
            bad.append((n, "no = with a space on both sides", l))
            continue
        ours, theirs = (x.strip().replace("\\=", "=") for x in l.split(" = ", 1))
        why = wrong(ours, theirs)
        if why:
            bad.append((n, why, l))
        elif ours in there:
            bad.append((n, "it is there twice, the first one counts", l))
        else:
            there[ours] = n
    all_ = {}
    for (title, part) in everything():
        for (w, _, _) in part:
            # The same sentence with numbers in its holes is the same.
            all_[re.sub(r"\{\d+\}", "{}", w)] = (title, w)
    mine = {re.sub(r"\{\d+\}", "{}", w): n for (w, n) in there.items()}
    if not name:
        print("The line with its name is missing: # name: ...\n")
    if len(raw) > 1_000_000 or len(lines) > 20_000:
        print("The file is too long: Scarlet takes 1 MB and 20,000 lines.\n")
    missing = [(t, w) for (k, (t, w)) in all_.items() if k not in mine]
    gone = [(n, k) for (k, n) in mine.items() if k not in all_]
    for (title, rows) in [("Lines that can't be used", [f"{n}: {why}: {l}" for (n, why, l) in bad]), ("No longer said, or changed", [f"{n}: {w}" for (n, w) in gone])]:
        if rows:
            print(f"{title}: {len(rows)}\n  " + "\n  ".join(rows) + "\n")
    if missing:
        print(f"Missing: {len(missing)}")
        last = ""
        for (t, w) in missing:
            if t != last:
                print(f"  # {t}")
                last = t
            print(f"  {escaped(w)} = ")
        print()
    print(f"{len(all_) - len(missing)} of {len(all_)} sentences are there.")
    return 1 if bad else 0

def main(args):
    if len(args) == 2 and not args[1].startswith("-"):
        return look_at(args[1])
    if len(args) != 1:
        print(__doc__.strip())
        return 2
    os.makedirs(os.path.join(HOME, "words"), exist_ok=True)
    words = template()
    with open(os.path.join(HOME, "words", "template.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write(words)
    print(f"words/template.txt: {sum(l.endswith(' = ') for l in words.splitlines())} sentences")
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))

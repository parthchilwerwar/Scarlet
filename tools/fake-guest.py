#!/usr/bin/env python3
"""A made-up agent that speaks the Agent Client Protocol, for tests: nothing it says comes from a model, and it reaches no network.

    fake-guest.py [MOOD ...]

Without a mood it behaves. What it does with a message is in the message itself, one word of these or several:
  think, plan, read, edit, write, command, long, wait (until it is stopped), deaf (it doesn't stop either), crash, fail, usage,
  through (says by which service it was told to answer)
Moods: silent (never answers), slow (half a second for everything), old (another protocol), rubbish (prints what is no message),
login (wants a login first), gate (can answer through a service that it is told), forgets (knows no earlier chat), replays (tells an earlier chat again), stubborn (stays when its input ends),
garbled (sends messages that make no sense among the good ones)."""
import json, os, sys, threading, time

MOODS = sys.argv[1:]
HERE = {"cwd": "", "n": 0, "stop": threading.Event(), "in": not "login" in MOODS, "answers": {}, "mode": "auto"}
LOCK = threading.Lock()


# On Windows Python would write other letters and other line ends than on the other systems, and than real agents.
sys.stdin.reconfigure(encoding="utf-8")
sys.stdout.reconfigure(encoding="utf-8", newline="\n")


def text_of(path):
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()


def send(x):
    if "slow" in MOODS:
        time.sleep(0.5)
    with LOCK:
        sys.stdout.write(json.dumps(x, ensure_ascii=False) + "\n")
        sys.stdout.flush()


def tell(**u):
    send({"jsonrpc": "2.0", "method": "session/update", "params": {"sessionId": "s1", "update": u}})


def ask(method, params):
    HERE["n"] += 1
    n = HERE["n"]
    box = HERE["answers"][n] = {"there": threading.Event()}
    send({"jsonrpc": "2.0", "id": n, "method": method, "params": {"sessionId": "s1", **params}})
    box["there"].wait()
    return box["it"]


def may(call, kind_no="reject_once"):
    r = ask("session/request_permission", {"toolCall": call, "options": [
        {"optionId": "allow-always", "name": "Yes, always", "kind": "allow_always"}, {"optionId": "allow", "name": "Yes", "kind": "allow_once"}, {"optionId": "no", "name": "No", "kind": kind_no}]})
    return (r.get("result") or {}).get("outcome", {}).get("optionId", "cancelled")


def say(words):
    tell(sessionUpdate="agent_message_chunk", content={"type": "text", "text": words})


def work(no, words, blocks):
    stop = HERE["stop"]
    path = os.path.join(HERE["cwd"], "a.txt")
    if "think" in words:
        for w in ["I look ", "at it."]:
            tell(sessionUpdate="agent_thought_chunk", content={"type": "text", "text": w})
    if "plan" in words:
        tell(sessionUpdate="plan", entries=[{"content": "Read", "priority": "high", "status": "completed"}, {"content": "Change", "priority": "high", "status": "in_progress"}, {"content": "Tell", "priority": "low", "status": "pending"}])
    if "blocks" in words:
        say(json.dumps(blocks))
    if "read" in words:
        r = ask("fs/read_text_file", {"path": os.path.join(HERE["cwd"], ".env") if "secret" in words else "/etc/hostname" if "outside" in words else path})
        say("It says: " + (r.get("result", {}).get("content") if "result" in r else "refused, " + r["error"]["message"]))
    if "edit" in words:
        old = text_of(path).split("\n")[0]
        call = {"toolCallId": "t1", "title": "Edit a.txt", "kind": "edit", "status": "pending", "content": [{"type": "diff", "path": path, "oldText": old, "newText": old.upper()}], "locations": [{"path": path}]}
        tell(sessionUpdate="tool_call", **call)
        got = may(call)
        if got.startswith("allow"):
            text = text_of(path).replace(old, old.upper(), 1)
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(text)
        tell(sessionUpdate="tool_call_update", toolCallId="t1", status="completed" if got.startswith("allow") else "failed")
        say("Chosen: " + got)
    if "write" in words:
        r = ask("fs/write_text_file", {"path": os.path.join(HERE["cwd"], "sub/new.txt" if "new" in words else "a.txt"), "content": "written by a guest\n"})
        say("Written." if "result" in r else "Not written: " + r["error"]["message"])
    if "command" in words:
        call = {"toolCallId": "t2", "title": "ls -la", "kind": "execute", "status": "pending", "rawInput": {"command": "ls -la && echo 'two  spaces'"}, "content": [{"type": "content", "content": {"type": "text", "text": "Look around"}}]}
        tell(sessionUpdate="tool_call", **call)
        got = may(call)
        tell(sessionUpdate="tool_call_update", toolCallId="t2", status="completed" if got.startswith("allow") else "failed", content=[{"type": "content", "content": {"type": "text", "text": "total 0"}}])
        say("Chosen: " + got)
    if "long" in words:
        for i in range(3000):
            if stop.is_set():
                break
            say(f"word{i} ")
    if "through" in words:
        gate = (HERE.get("gate") or {}).get("gateway") or {}
        said = json.dumps([gate.get("baseUrl"), gate.get("headers"), os.environ.get("ANTHROPIC_MODEL"), sorted(k for k in os.environ if "KEY" in k or "TOKEN" in k), any("sk-" in a for a in sys.argv)])
        say("Through: " + said)
    if "usage" in words:
        tell(sessionUpdate="usage_update", used=23400, size=200000, cost={"amount": 0.1249, "currency": "USD"})
    if "crash" in words:
        sys.stderr.write("Error: it fell over\n")
        sys.stderr.flush()
        os._exit(3)
    if "deaf" in words:
        time.sleep(3600)
    if "wait" in words:
        say("I wait.")
        stop.wait()
    if "fail" in words:
        return send({"jsonrpc": "2.0", "id": no, "error": {"code": -32603, "message": "Internal error", "data": {"details": "The model is away."}}})
    if not any(w in words for w in ["read", "edit", "write", "command", "long", "wait", "blocks", "through"]):
        say("Hello from **somebody else**.")
    send({"jsonrpc": "2.0", "id": no, "result": {"stopReason": "cancelled" if stop.is_set() else "end_turn"}})


MODES = {"currentModeId": "auto", "availableModes": [{"id": "auto", "name": "Auto", "description": "Decides by itself"}, {"id": "default", "name": "Always ask"}, {"id": "bypassPermissions", "name": "Never ask"}]}
KNOBS = [{"id": "model", "name": "Model", "category": "model", "type": "select", "currentValue": "big", "options": [{"value": "big", "name": "Big"}, {"value": "small", "name": "Small"}]}]


def heard(m):
    no, method, p = m.get("id"), m.get("method"), m.get("params") or {}
    if method is None:
        box = HERE["answers"].pop(no, None)
        if box:
            box["it"] = m
            box["there"].set()
        return
    if "silent" in MOODS:
        return
    good = lambda r: send({"jsonrpc": "2.0", "id": no, "result": r})
    bad = lambda c, w: send({"jsonrpc": "2.0", "id": no, "error": {"code": c, "message": w}})
    if method == "initialize":
        good({"protocolVersion": 9 if "old" in MOODS else 1, "agentCapabilities": {"loadSession": "replays" in MOODS, "sessionCapabilities": {} if "replays" in MOODS else {"resume": {}}, "promptCapabilities": {"embeddedContext": True}},
              "agentInfo": {"name": "made-up", "title": "Made up", "version": "0.1"},
              "authMethods": [{"id": "term", "name": "Log in", "type": "terminal", "args": ["login", "--now"]}, {"id": "self", "name": "By itself"}] + ([{"id": "gateway", "name": "Gateway"}] if "gate" in MOODS else [])})
    elif method == "authenticate":
        HERE["in"] = True
        HERE["gate"] = p.get("_meta")
        good({})
    elif method == "session/new":
        HERE["cwd"] = p["cwd"]
        if not HERE["in"]:
            return bad(-32000, "Authentication required")
        good({"sessionId": "s1", "modes": MODES, "configOptions": KNOBS})
        tell(sessionUpdate="available_commands_update", availableCommands=[{"name": "review", "description": "Looks at what changed", "input": {"hint": "what"}}, {"name": "compact", "description": "Makes room", "input": None}])
    elif method in ("session/resume", "session/load"):
        HERE["cwd"] = p["cwd"]
        if "forgets" in MOODS:
            return bad(-32002, "No such session")
        if method == "session/load":
            say("from before")
        good({"modes": MODES, "configOptions": KNOBS})
    elif method == "session/set_mode":
        HERE["mode"] = p["modeId"]
        good({})
    elif method == "session/set_config_option":
        KNOBS[0]["currentValue"] = p["value"]
        good({"configOptions": KNOBS})
    elif method == "session/prompt":
        HERE["stop"] = threading.Event()
        words = " ".join(b.get("text", "") for b in p["prompt"])
        if "garbled" in MOODS:
            sys.stdout.write('{"jsonrpc":"2.0","method":"session/update","params":{"sessionId":"s1","update":{"sessionUpdate":"tool_call"}}}\n{"jsonrpc":"2.0","method":"session/update","params":7}\n[]\n{"jsonrpc":"2.0","id":"x","method":"terminal/create","params":{}}\n{"jsonrpc":"2.0","id":99,"method":"session/request_permission","params":{"options":3}}\n')
        threading.Thread(target=work, args=(no, words, p["prompt"]), daemon=True).start()
    elif method == "session/cancel":
        HERE["stop"].set()
    elif no is not None:
        bad(-32601, "Unknown")


if "rubbish" in MOODS:
    print("npm warn something\n\x00\x01 {not json", flush=True)
for l in sys.stdin:
    if l.strip():
        heard(json.loads(l))
if "stubborn" in MOODS:
    time.sleep(3600)

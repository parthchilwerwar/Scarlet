"""A small stand-in for an OpenAI-compatible service, for tests. It answers from this computer only and costs nothing.

    python3 tools/fake-ai.py [PORT]      prints "http://127.0.0.1:PORT/v1" when it is ready

The model's name says what happens:
  good      a short reply in Markdown, in small pieces that cut letters in two
  slow      a long reply, a word every 20 ms          endless   one that never ends
  thinks    thinks first, as reasoning models do      whole     one answer instead of a stream
  busy      429, wait 7 seconds                       cut       the connection ends in the middle
  full      as long as it may be                      broken    500 with a page of HTML
  long      400, too much to read                     sad       an error in the middle of a stream
  echo      says back what it was sent, and whether a key came with it
  helper    lists the files, reads src/main.rs and README.md, proposes a change to each, and says so
            asked about calc.py, it proposes tests for it and runs them, puts right what they find, and runs them again
  steps     asks for what the message says: {"steps": [[["read_file", {"path": "a.rs"}]], ...]}, a list for each round
  loop      asks for the files again and again, until it may not        stubborn  also when it may not
  notools   400 when there are tools        lines     the lines it was given last, with a comment behind each
Any other name is a model it doesn't have. With a key it must be "right-key", or what FAKE_AI_KEY says; the model "locked" doesn't answer without one.
"""
import json
import os
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MODELS = ["good", "slow", "endless", "thinks", "whole", "busy", "cut", "full", "broken", "long", "sad", "echo", "locked", "helper", "steps", "loop", "stubborn", "notools", "lines"]
REPLY = """Here is **what** to change, in `main.rs`:

```rust
fn main() {
    let files = list("."); // नमस्ते 🎉
}
```

- one
- two, with a [link](https://example.com/)

| a | b |
|---|---|
| 1 | 2 |

Done — that's all."""


class Fake(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def tell(self, status, body, kind="application/json", more=()):
        data = body.encode() if isinstance(body, str) else json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        for k, v in more:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def refused(self):
        key = self.headers.get("Authorization", "")
        if key and key != "Bearer " + os.environ.get("FAKE_AI_KEY", "right-key"):
            self.tell(401, {"error": {"message": "Incorrect API key provided: " + key[7:]}})
            return True
        return False

    def do_GET(self):
        if self.path == "/v1/models" and not self.refused():
            self.tell(200, {"object": "list", "data": [{"id": m} for m in MODELS]})
        elif self.path != "/v1/models":
            self.tell(404, {"error": "no such place"})

    def do_POST(self):
        q = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.refused():
            return
        m = q["model"]
        if m == "locked" and not self.headers.get("Authorization"):
            return self.tell(401, {"error": {"message": "You didn't provide an API key."}})
        if m == "busy":
            return self.tell(429, {"error": {"message": "Rate limit reached"}}, more=[("Retry-After", "7")])
        if m == "broken":
            return self.tell(500, "<html><h1>Oh no</h1></html>", "text/html")
        if m == "long":
            return self.tell(400, {"error": {"message": "This model's maximum context length is 4096 tokens."}})
        if m == "whole":
            return self.tell(200, {"choices": [{"message": {"role": "assistant", "content": "All at once: ü."}, "finish_reason": "stop"}]})
        if m not in MODELS:
            return self.tell(404, {"error": {"message": f'model "{m}" not found, try pulling it first'}})
        if m == "notools" and "tools" in q:
            return self.tell(400, {"error": {"message": "registry.ollama.ai/library/notools:latest does not support tools", "type": "api_error"}})
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True

        def raw(data):
            self.wfile.write(data)
            self.wfile.flush()

        def piece(finish=None, **delta):
            # Not escaped, so that letters of several bytes go over the wire.
            raw(("data: " + json.dumps({"choices": [{"index": 0, "delta": delta, "finish_reason": finish}]}, ensure_ascii=False) + "\n\n").encode())

        def ask(steps):
            """Asks for steps as the big services do: names first, then the arguments in small pieces, all mixed up."""
            for i, (name, _) in enumerate(steps):
                piece(tool_calls=[{"index": i, "id": f"call_{len(q['messages'])}_{i}", "type": "function", "function": {"name": name, "arguments": ""}}])
            all_ = [json.dumps(args, ensure_ascii=False) for _, args in steps]
            for at in range(0, max(map(len, all_)), 9):
                for i, args in enumerate(all_):
                    if args[at : at + 9]:
                        piece(tool_calls=[{"index": i, "function": {"arguments": args[at : at + 9]}}])
            piece(finish="tool_calls")
            raw(b"data: [DONE]\n\n")

        # What was asked for since the person last said something, and what came of it.
        last = max((i for i, x in enumerate(q["messages"]) if x["role"] == "user"), default=0)
        since = q["messages"][last + 1 :]
        rounds = sum(1 for x in since if x.get("tool_calls"))
        results = [x["content"] for x in since if x["role"] == "tool"]
        closed = q.get("tool_choice") == "none"

        try:
            raw(b": hello\n\n")
            if m == "echo":
                key = self.headers.get("Authorization")
                piece(content=json.dumps({"key": bool(key), "model": m, "messages": q["messages"]}, ensure_ascii=False))
            elif m == "slow" or m == "endless":
                n = 0
                while m == "endless" or n < 400:
                    piece(content=f"word{n} " + ("\n\n" if n % 60 == 59 else ""))
                    n += 1
                    time.sleep(0.02)
            elif m == "thinks":
                piece(role="assistant", content="", reasoning="Let me see.")
                time.sleep(0.1)
                piece(content="Thought about it.")
            elif m == "helper" and ("calc.py" in q["messages"][last]["content"] or "/new problems" in q["messages"][last]["content"]):
                test = "import unittest\n\nfrom calc import mean\n\n\nclass Mean(unittest.TestCase):\n    def test_of_three(self):\n        self.assertEqual(mean([1, 2, 3]), 2)\n"
                run = ("run_command", {"command": "python3 -m unittest -v tests.test_calc", "why": "To see whether the tests pass."})
                if "/new problems" in q["messages"][last]["content"]:
                    piece(content="I heard: " + q["messages"][last]["content"])
                elif rounds == 0:
                    piece(content="I'll read it first.")
                    return ask([("read_file", {"path": "calc.py"})])
                elif rounds == 1:
                    return ask([("propose_file", {"path": "tests/test_calc.py", "text": test}), run])
                elif rounds == 2 and "Exit code 1" in results[-1]:
                    piece(content="The mean divides by one too few.")
                    return ask([("propose_edit", {"path": "calc.py", "old_text": "(len(xs) - 1)", "new_text": "len(xs)"}), run])
                else:
                    piece(content="All tests pass now." if "Exit code 0" in results[-1] else "It didn't work out: " + results[-1])
            elif m == "helper":
                plan = [
                    [("list_files", {})],
                    [("read_file", {"path": "src/main.rs"}), ("read_file", {"path": "README.md"})],
                    [("propose_edit", {"path": "src/main.rs", "old_text": "0..files.len() - 1", "new_text": "0..files.len()"})],
                    [("propose_edit", {"path": "src/main.rs", "old_text": "    Ok(())\n", "new_text": "    println!(\"{} files\", files.len());\n    Ok(())\n"}), ("propose_edit", {"path": "README.md", "old_text": "files", "new_text": "all files"})],
                ]
                time.sleep(0.3)
                if rounds < len(plan):
                    if rounds == 0:
                        piece(content="I'll look at the project first.")
                    return ask(plan[rounds])
                piece(content="The loop left out the last file. I proposed `0..files.len()` and a line with the number of files.")
            elif m == "steps" and "/new problems" in q["messages"][last]["content"]:
                piece(content="I heard: " + q["messages"][last]["content"])
            elif m == "steps":
                plan = json.loads(q["messages"][last]["content"][q["messages"][last]["content"].index('{"steps"') :])["steps"]
                if rounds < len(plan):
                    return ask(plan[rounds])
                piece(content="\n===\n".join(results))
            elif m in ("loop", "stubborn"):
                if not closed or m == "stubborn":
                    return ask([("list_files", {})] * 4)
                piece(content=f"Enough after {len(results)}: {(results or ['nothing'])[-1]}")
            elif m == "lines":
                text = q["messages"][last]["content"]
                chosen = text[text.rindex("<file-") :]
                chosen = chosen[chosen.index("\n") + 1 : chosen.index("\n</file-")]
                for word in ["Here", " it", " is:\n", "```rust\n"] + [l + " // changed\n" for l in chosen.split("\n")] + ["```\n"]:
                    piece(content=word)
                    time.sleep(0.05)
            elif m == "sad":
                piece(content="Some of it")
                raw(b'data: {"error": {"message": "The engine is overloaded"}}\n\n')
                return
            else:
                all_ = b"".join(("data: " + json.dumps({"choices": [{"delta": {"content": REPLY[i : i + 3]}}]}, ensure_ascii=False) + "\r\n\r\n").encode() for i in range(0, len(REPLY), 3))
                if m == "cut":
                    all_ = all_[: len(all_) // 2]
                for i in range(0, len(all_), 97):
                    raw(all_[i : i + 97])
                if m == "cut":
                    return
            piece(finish="length" if m == "full" else "stop")
            raw(b"data: [DONE]\n\n")
        except (BrokenPipeError, ConnectionResetError):
            pass


if __name__ == "__main__":
    server = ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 0), Fake)
    server.daemon_threads = True
    print(f"http://127.0.0.1:{server.server_port}/v1", flush=True)
    server.serve_forever()

#!/usr/bin/env python3
"""Makes a project with everything that is odd in old and large ones, to try an editor on.

    tools/messy.py FOLDER        the folder must not be there yet

Texts in old encodings, with and without a byte order mark, every kind of line end and all of them mixed, a line of 5 MB, 300,000 lines, empty files, NUL
bytes in a text, names with spaces, quotes, line ends, emoji and 250 letters, links in a circle and into nowhere, files nobody may read, a folder 60 deep, 20,000
files that Git leaves out, a merge that isn't finished, a file with its sides still in it, a name that differs only in its capitals, a secret, and a pipe that
never answers. `ODD.md` in it says what is where.
"""
import os, subprocess, sys

if len(sys.argv) != 2 or os.path.exists(sys.argv[1]): sys.exit(__doc__)
root = os.path.abspath(sys.argv[1])
said = []

def put(name, data, what=""):
    p = os.path.join(root.encode(), name if isinstance(name, bytes) else name.encode())
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f: f.write(data if isinstance(data, bytes) else data.encode())
    if what: said.append(f"- `{name!r}`: {what}" if isinstance(name, bytes) else f"- `{name}`: {what}")
def git(*a, ok=True):
    e = dict(os.environ, GIT_AUTHOR_NAME="Odd", GIT_AUTHOR_EMAIL="odd@example.com", GIT_COMMITTER_NAME="Odd", GIT_COMMITTER_EMAIL="odd@example.com", GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_SYSTEM="/dev/null")
    r = subprocess.run(["git", "-C", root, *a], env=e, capture_output=True, text=True)
    if ok and r.returncode: sys.exit(f"git {a}: {r.stderr}")

os.makedirs(root)
git("init", "-q", "-b", "main")
code = "def add(a, b):\n    # Grüße, naïve café – ½ €\n    return a + b\n"
put("text/utf8.py", code); put("text/utf8-bom.py", b"\xef\xbb\xbf" + code.encode(), "UTF-8 with a mark")
put("text/latin1.py", code.replace("–", "-").replace("€", "E").encode("latin-1"), "Latin-1"); put("text/cp1252.py", code.encode("cp1252"), "Windows-1252")
put("text/utf16le.txt", b"\xff\xfe" + code.encode("utf-16-le"), "UTF-16 with a mark, as Windows wrote it"); put("text/utf16be.txt", b"\xfe\xff" + code.encode("utf-16-be"), "the other way round")
put("text/sjis.txt", "日本語のテキスト\nこれは古いファイルです\n".encode("shift-jis"), "Shift-JIS"); put("text/gbk.txt", "简体中文\n旧文件\n".encode("gbk"), "GBK"); put("text/koi8.txt", "Привет, мир\n".encode("koi8-r"), "KOI8-R")
put("text/cut.py", code.encode()[:20], "UTF-8 that ends in the middle of a letter"); put("text/one-bad-byte.py", code.encode() + b"x = '\xff'\n", "UTF-8 with one wrong byte")
put("text/nul.c", b"int a;\n\0\0int b;\n", "NUL bytes in a text"); put("text/picture.png", b"\x89PNG\r\n\x1a\n" + bytes(range(256)) * 40, "not a text")
put("ends/crlf.js", "let a = 1;\r\nlet b = 2;\r\n"); put("ends/cr.txt", "one\rtwo\rthree\r", "only returns, as on old Macs"); put("ends/mixed.js", "let a = 1;\r\nlet b = 2;\nlet c = 3;\rlet d = 4;\n\r", "every kind of line end")
put("ends/none.txt", "no end of line"); put("ends/empty.txt", ""); put("ends/only-ends.txt", "\n" * 5000); put("ends/separators.txt", "a\u2028b\u2029c\x0bd\x0ce\x85f\n", "line ends that only some know")
put("large/one-line.js", "var a=[" + "{\"k\":\"vé\"}," * 420_000 + "0];", "one line of 5 MB"); put("large/many-lines.sql", "".join(f"INSERT INTO t VALUES ({i}, 'row {i}');\n" for i in range(300_000)), "300,000 lines")
put("large/wide.csv", "\n".join(",".join(f"c{j}" for j in range(4000)) for _ in range(200)) + "\n", "lines of 20 KB"); put("large/deep.json", "[" * 20_000 + "]" * 20_000, "20,000 brackets in each other")
put("large/tabs.c", "\t" * 300 + "x;\n" + "\tif (a) {\n" * 200 + "}\n" * 200)
put("odd letters/हिन्दी.txt", "नमस्ते दुनिया, क्षत्रिय\n"); put("odd letters/عربي.txt", "مرحبا بالعالم abc 123\n"); put("odd letters/emoji 👩‍👩‍👧‍👦.md", "# 👩‍👩‍👧‍👦 🇮🇳 e\u0301 é \u200bhidden\u200b \u202eright to left\u202c\n", "letters made of several, hidden ones, and one that turns the direction")
put("names/with space.py", code); put("names/quote'\"`$(touch x).py", code, "a name that a shell would run"); put("names/-rf", "x\n"); put("names/#hash%20?.md", "# x\n"); put("names/@at.py", code); put("names/new\nline.txt", "x\n", "a line end in the name")
put("names/" + "l" * 250, "x\n", "250 letters"); put(b"names/not-utf8-\xff\xe9.txt", b"x\n", "a name that isn't UTF-8"); put("names/Case.txt", "a\n"); put("names/case.txt", "b\n", "differs only in its capitals")
put("/".join(["deep"] + ["d" * 20] * 60) + "/end.txt", "here\n", "60 folders deep"); put(".env", "TOKEN=not-a-real-one\n", "a secret, which no agent may read by itself"); put("src/server.pem", "-----BEGIN PRIVATE KEY-----\nnot a real one\n-----END PRIVATE KEY-----\n", "looks like a key")
put(".gitignore", "node_modules/\nbuild/\n.env\n*.log\n"); put("build/out.log", "x\n" * 10)
for i in range(200):
    for j in range(100): put(f"node_modules/pkg-{i}/lib/f{j}.js", f"module.exports = {j}\n")
said.append("- `node_modules`: 20,000 files that Git leaves out")
for i in range(3000): put(f"many/file-{i:04}.txt", f"{i}\n")
said.append("- `many`: 3,000 files in one folder")
os.symlink(".", f"{root}/links-self"); os.makedirs(f"{root}/links"); os.symlink("..", f"{root}/links/up"); os.symlink("b", f"{root}/links/a"); os.symlink("a", f"{root}/links/b"); os.symlink("nowhere", f"{root}/links/broken"); os.symlink("/etc/hostname", f"{root}/links/outside")
said.append("- `links`: up, in a circle, into nowhere, out of the project")
put("conflict.py", code); git("add", "-A"); git("commit", "-q", "-m", "Everything odd"); git("switch", "-q", "-c", "other")
put("conflict.py", code.replace("a + b", "a - b")); put("text/utf8.py", code + "# other\n"); git("commit", "-qam", "Theirs"); git("switch", "-q", "main")
put("conflict.py", code.replace("a + b", "b + a")); git("commit", "-qam", "Ours"); git("merge", "-q", "other", ok=False)
said.append("- `conflict.py`: a merge that isn't finished")
put("ends/crlf.js", "let a = 1;\nlet b = 2;\n"); os.remove(f"{root}/many/file-0007.txt"); os.rename(f"{root}/many/file-0008.txt", f"{root}/many/moved.txt")
put("closed/file.txt", "x\n"); os.chmod(f"{root}/closed/file.txt", 0); os.mkfifo(f"{root}/pipe")
said += ["- `closed/file.txt`: nobody may read it (root still can)", "- `pipe`: opening it waits for ever"]
put("ODD.md", "# What is odd here\n\nMade by `tools/messy.py` of Scarlet.\n\n" + "\n".join(said) + "\n")
print(root)

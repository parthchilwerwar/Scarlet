#!/usr/bin/env python3
"""Writes the project that the editors are compared with: always the same, letter for letter.

    tools/compare-files.py FOLDER

FOLDER/src gets small.rs (200 lines), large.rs (150,000) and huge.rs (1,300,000). Their first screens have hardly a letter in the same place,
so that no picture of one file can pass for one of another. Line 2 is empty: there the keys are typed, after "// ", so that nobody offers to finish them.
"""
import hashlib, os, random, sys

def small(i, r): return f"""/// Adds up what caller {i} gave, number {r.randrange(1000)}.
pub fn step_{i}(list: &[u64], more: u64) -> u64 {{
    let mut sum = {r.randrange(1000)};
    for x in list {{
        if *x > {r.randrange(1000)} {{ sum += x * more; }}
    }}
    println!("step {i}: {{}}", sum);
    sum
}}

"""
def large(i, r): return f"""#[derive(Clone, Debug, PartialEq)]
pub enum Shape{i} {{ Round(f32), Square {{ side: u32 }}, Other }}
impl Shape{i} {{
    /// How much room it takes, at most {r.randrange(1000)}.
    pub fn room(&self) -> f32 {{ match self {{
        Shape{i}::Round(r) => r * r * {r.randrange(1000)}.0,
        Shape{i}::Square {{ side }} => (side * side) as f32,
        Shape{i}::Other => {r.randrange(1000)}.5,
    }} }}
}}
"""
def huge(i, r): return f"""const WORDS_{i}: [&str; 3] = ["{r.choice(WORDS)}", "{r.choice(WORDS)}", "{r.choice(WORDS)}"];
static LIMIT_{i}: usize = {r.randrange(1000)} + WORDS_{i}.len();
mod part_{i} {{
    use super::*;
    pub fn find(text: &str) -> Option<usize> {{
        // The first of the words that is in it, else nothing.
        WORDS_{i}.iter().position(|w| text.contains(w))
    }}
    pub type Found = Result<usize, String>; // {r.randrange(1000)}
}}
"""
WORDS = "apple bridge candle desert engine forest garden harbor island jungle kitten ladder market needle orange pencil quarry ribbon silver tunnel".split()

def main(top):
    os.makedirs(f"{top}/src", exist_ok=True)
    texts = {"Cargo.toml": '[package]\nname = "compared"\nversion = "0.1.0"\nedition = "2021"\n', "README.md": "# Compared\n\nMade by tools/compare-files.py.\n"}
    for name, block, lines in (("small", small, 200), ("large", large, 150_000), ("huge", huge, 1_300_000)):
        r = random.Random(name)
        # Two lines at the top, and the last block is shorter by two.
        body = "".join(block(i, r) for i in range(lines // 10)).split("\n")
        texts[f"src/{name}.rs"] = "\n".join([f"// The {name} file.", "", *body[:lines - 2]]) + "\n"
    for path, text in texts.items():
        # Bytes, so that Windows writes the same line ends.
        with open(f"{top}/{path}", "wb") as f: f.write(text.encode())
        print(f"{hashlib.sha256(text.encode()).hexdigest()}  {len(text):>10} bytes  {text.count(chr(10)):>9} lines  {path}")

if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    main(sys.argv[1])

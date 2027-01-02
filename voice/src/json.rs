//! The little JSON that is needed here: one object in each line, of which only the strings at its top matter.

/// The strings at the top of an object, by name. None: not an object. What else it holds is passed over.
pub fn strings(line: &str) -> Option<Vec<(String, String)>> {
    let mut r = Reader { b: line.as_bytes(), at: 0 };
    let mut found = Vec::new();
    r.need(b'{')?;
    if r.next_is(b'}') {
        r.at += 1;
    } else {
        loop {
            let name = r.string()?;
            r.need(b':')?;
            if r.next_is(b'"') {
                found.push((name, r.string()?));
            } else {
                r.skip()?;
            }
            if r.next_is(b',') {
                r.at += 1;
            } else {
                r.need(b'}')?;
                break;
            }
        }
    }
    r.space();
    (r.at == r.b.len()).then_some(found)
}

struct Reader<'a> {
    b: &'a [u8],
    at: usize,
}

impl Reader<'_> {
    fn space(&mut self) {
        while self.b.get(self.at).is_some_and(u8::is_ascii_whitespace) {
            self.at += 1;
        }
    }

    fn next_is(&mut self, c: u8) -> bool {
        self.space();
        self.b.get(self.at) == Some(&c)
    }

    fn need(&mut self, c: u8) -> Option<()> {
        self.next_is(c).then(|| self.at += 1)
    }

    fn string(&mut self) -> Option<String> {
        self.need(b'"')?;
        let mut out = Vec::new();
        loop {
            let c = *self.b.get(self.at)?;
            self.at += 1;
            match c {
                b'"' => return String::from_utf8(out).ok(),
                b'\\' => {
                    let e = *self.b.get(self.at)?;
                    self.at += 1;
                    let c = match e {
                        b'n' => '\n',
                        b't' => '\t',
                        b'r' => '\r',
                        b'b' => '\u{8}',
                        b'f' => '\u{c}',
                        b'"' | b'\\' | b'/' => char::from(e),
                        b'u' => self.unicode()?,
                        _ => return None,
                    };
                    out.extend(c.encode_utf8(&mut [0; 4]).as_bytes());
                }
                _ => out.push(c),
            }
        }
    }

    fn four(&mut self) -> Option<u32> {
        let d = self.b.get(self.at..self.at + 4)?;
        if !d.iter().all(u8::is_ascii_hexdigit) {
            return None;
        }
        self.at += 4;
        u32::from_str_radix(std::str::from_utf8(d).ok()?, 16).ok()
    }

    /// After `\u`. A half of a pair without its other half becomes the sign for "not readable".
    fn unicode(&mut self) -> Option<char> {
        let a = self.four()?;
        if (0xD800..0xDC00).contains(&a) && self.b.get(self.at..self.at + 2) == Some(b"\\u") {
            let back = self.at;
            self.at += 2;
            let b = self.four()?;
            if (0xDC00..0xE000).contains(&b) {
                return char::from_u32(0x10000 + ((a - 0xD800) << 10) + (b - 0xDC00));
            }
            self.at = back;
        }
        Some(char::from_u32(a).unwrap_or('\u{FFFD}'))
    }

    /// Passes over a value that isn't a string. Counts brackets instead of calling itself, so depth can't hurt it.
    fn skip(&mut self) -> Option<()> {
        let mut deep = 0usize;
        loop {
            self.space();
            match *self.b.get(self.at)? {
                b'"' => {
                    self.string()?;
                }
                b'{' | b'[' => {
                    deep += 1;
                    self.at += 1;
                }
                b'}' | b']' => {
                    deep = deep.checked_sub(1)?;
                    self.at += 1;
                }
                b',' | b':' if deep > 0 => self.at += 1,
                _ => {
                    let from = self.at;
                    while self.b.get(self.at).is_some_and(|c| c.is_ascii_alphanumeric() || b"+-.".contains(c)) {
                        self.at += 1;
                    }
                    if self.at == from {
                        return None;
                    }
                }
            }
            if deep == 0 {
                return Some(());
            }
        }
    }
}

/// Adds a string with its quotes.
pub fn write(out: &mut String, s: &str) {
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if c < ' ' || c == '\u{7f}' => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
}

#[cfg(test)]
mod tests {
    use super::*;

    fn one(line: &str) -> Option<Vec<(String, String)>> {
        strings(line)
    }

    fn pair(a: &str, b: &str) -> (String, String) {
        (a.into(), b.into())
    }

    #[test]
    fn reads_what_scarlet_sends() {
        assert_eq!(one(r#"{"do":"stop"}"#), Some(vec![pair("do", "stop")]));
        assert_eq!(one(" { \"names\" : \"main.blood, \\\"Ünï\\\"\\n\" , \"x\" : 1 } \r"), Some(vec![pair("names", "main.blood, \"Ünï\"\n")]));
        assert_eq!(one("{}"), Some(vec![]));
        assert_eq!(one(r#"{"a":"\u0939\u093f \ud83e\ude78 \ud83e x \/"}"#), Some(vec![pair("a", "हि 🩸 \u{FFFD} x /")]));
    }

    #[test]
    fn passes_over_the_rest() {
        assert_eq!(one(r#"{"a":[1,{"do":"stop"},"]}"],"b":{"do":"x"},"c":null,"d":-1.5e+3,"do":"stop"}"#), Some(vec![pair("do", "stop")]));
    }

    #[test]
    fn says_no_to_what_is_none() {
        for bad in ["", "stop", "[]", "\"do\"", "{", "}", "{\"do\"", "{\"do\":", "{\"do\":}", "{\"do\":\"stop\"", "{\"do\":\"stop\"}}", "{\"do\":\"st", "{\"a\":\"\\x\"}", "{\"a\":\"\\u12\"}", "{\"a\":\"\\u+123\"}", "{\"a\":]}", "{\"a\":[}", "{,}", "{\"a\":1,}", "{'a':'b'}", "\0"] {
            assert_eq!(one(bad), None, "{bad:?}");
        }
        let deep = format!("{{\"a\":{}{}}}", "[".repeat(200_000), "]".repeat(200_000));
        assert_eq!(one(&deep), Some(vec![]));
        assert_eq!(one(&deep[..200_000]), None);
    }

    #[test]
    fn writes_what_it_can_read_again() {
        for s in ["", "a \"b\" \\ \n\r\t \u{1} \u{7f}", "नमस्ते 你好 🩸"] {
            let mut line = String::from("{\"t\":");
            write(&mut line, s);
            line.push('}');
            assert!(!line.contains('\n'), "one line");
            assert_eq!(one(&line), Some(vec![pair("t", s)]));
        }
    }
}

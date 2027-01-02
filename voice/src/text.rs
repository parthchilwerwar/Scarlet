//! From the recognition's words to text that can stand in a message, and from names of files to words that somebody says.

use tinyasr::{Event, Word};

/// The text so far. `sure` stays as it is, `open` can still change. Put side by side, with nothing between them, they are the whole text.
#[derive(Default)]
pub struct Text {
    pub sure: String,
    pub open: String,
}

impl Text {
    /// Takes in what the recognition reports. True: the text is another one now.
    pub fn take(&mut self, events: Vec<Event>) -> bool {
        let mut new = false;
        for e in events {
            match e {
                // What is open comes again after a commit if something still is.
                Event::Commit(words) => {
                    add(&mut self.sure, "", &words);
                    self.open.clear();
                    new = true;
                }
                Event::Replace(words) => {
                    self.sure.clear();
                    add(&mut self.sure, "", &words);
                    new = true;
                }
                Event::Partial { open, tail } => {
                    let mut text = String::new();
                    add(&mut text, &self.sure, &open);
                    add(&mut text, &self.sure, &tail);
                    new |= text != self.open;
                    self.open = text;
                }
                Event::Eou { .. } => {}
            }
        }
        new
    }

    pub fn whole(&self) -> String {
        format!("{}{}", self.sure, self.open)
    }
}

/// Adds words to `out`, which goes on after `before`, with a space where one belongs.
fn add(out: &mut String, before: &str, words: &[Word]) {
    for w in words {
        let last = out.chars().next_back().or_else(|| before.chars().next_back());
        // Line ends come as words of their own, with no space on either side.
        let first = w.text.chars().next();
        let near = match (last, first) {
            (None, _) | (_, None) => true,
            (Some(a), Some(b)) => w.join || a.is_whitespace() || b.is_whitespace() || (tight(a) && tight(b)),
        };
        if !near {
            out.push(' ');
        }
        out.push_str(tidy(&w.text));
    }
}

/// For some languages the recognition doesn't know their own full stops and puts ours behind them: `です。.` or `です。...`
fn tidy(word: &str) -> &str {
    let bare = word.trim_end_matches('.');
    if bare.ends_with(['。', '？', '！', '।', '۔', '؟', '។']) { bare } else { word }
}

/// Chinese and Japanese have no spaces, not even after a sentence, where the recognition begins a new word. Korean has them.
fn tight(c: char) -> bool {
    matches!(c, '\u{2E80}'..='\u{312F}' | '\u{3190}'..='\u{9FFF}' | '\u{F900}'..='\u{FAFF}' | '\u{FE30}'..='\u{FE4F}' | '\u{FF00}'..='\u{FFEF}' | '\u{20000}'..='\u{3FFFF}')
}

/// So much of the names is looked at; only about thirty of the words can count anyway.
const MOST: usize = 20_000;

/// Takes names apart into words: nobody says the line in `guest_worker.blood`, and the recognition passes over a word that has one. `readText`
/// stays whole, because that is how it should be written.
pub fn words_of(names: &str) -> String {
    let end = (0..=names.len().min(MOST)).rev().find(|&i| names.is_char_boundary(i)).unwrap_or(0);
    let mut seen = std::collections::HashSet::new();
    let mut out = String::new();
    for w in names[..end].split(|c: char| !(c.is_alphanumeric() || c == '\'' || c == '’' || mark(c))) {
        if !w.is_empty() && seen.insert(w) {
            out.push_str(w);
            out.push(' ');
        }
    }
    out
}

/// Vowel signs and the like, which are parts of a word although they aren't letters: in Hindi, Thai and others, and accents of their own.
fn mark(c: char) -> bool {
    matches!(c, '\u{0300}'..='\u{036F}' | '\u{0900}'..='\u{0DFF}' | '\u{0E00}'..='\u{0EFF}' | '\u{1000}'..='\u{109F}' | '\u{1780}'..='\u{17FF}' | '\u{200C}' | '\u{200D}')
}

#[cfg(test)]
mod tests {
    use super::*;

    fn words(ws: &[&str]) -> Vec<Word> {
        ws.iter().map(|w| Word { text: w.trim_start_matches('+').into(), start: 0.0, end: 0.0, join: w.starts_with('+') }).collect()
    }

    fn commit(ws: &[&str]) -> Event {
        Event::Commit(words(ws))
    }

    fn partial(open: &[&str], tail: &[&str]) -> Event {
        Event::Partial { open: words(open), tail: words(tail) }
    }

    #[test]
    fn what_is_open_goes_on_after_what_is_sure() {
        let mut t = Text::default();
        assert!(t.take(vec![partial(&[], &["Hel"])]));
        assert_eq!((t.sure.as_str(), t.open.as_str()), ("", "Hel"));
        assert!(t.take(vec![partial(&["Hello,"], &["this", "is"])]));
        assert_eq!(t.whole(), "Hello, this is");
        assert!(!t.take(vec![partial(&["Hello,"], &["this", "is"]), Event::Eou { at: 1.0, p: 0.2 }]), "the same again is no news");
        assert!(t.take(vec![commit(&["Hello,", "this", "is", "it."]), partial(&[], &["And"])]));
        assert_eq!((t.sure.as_str(), t.open.as_str()), ("Hello, this is it.", " And"));
        assert!(t.take(vec![commit(&["And", "on."])]));
        assert_eq!((t.sure.as_str(), t.open.as_str()), ("Hello, this is it. And on.", ""));
    }

    #[test]
    fn no_spaces_where_there_are_none() {
        let mut t = Text::default();
        t.take(vec![commit(&["你", "+好", "+。"]), partial(&["我", "+用"], &["+Blood", "写"])]);
        assert_eq!(t.whole(), "你好。我用Blood 写");
        let mut t = Text::default();
        t.take(vec![commit(&["日本語です。"]), commit(&["そうです。"])]);
        assert_eq!(t.whole(), "日本語です。そうです。");
        let mut t = Text::default();
        t.take(vec![commit(&["日本語です。."]), partial(&["そうです。..."], &[])]);
        assert_eq!((t.sure.as_str(), t.open.as_str()), ("日本語です。", "そうです。"));
        let mut t = Text::default();
        t.take(vec![commit(&["3.", "And", "so..."])]);
        assert_eq!(t.whole(), "3. And so...");
        let mut t = Text::default();
        t.take(vec![commit(&["한국어", "문장."]), commit(&["नमस्ते", "दुनिया।"]), commit(&["មក", "+ដល់"])]);
        assert_eq!(t.whole(), "한국어 문장. नमस्ते दुनिया। មកដល់");
    }

    #[test]
    fn line_ends_have_no_spaces() {
        let mut t = Text::default();
        t.take(vec![commit(&["old"]), Event::Replace(words(&["One.", "+\n\n", "Two.", "+\n", "+Three."]))]);
        assert_eq!(t.whole(), "One.\n\nTwo.\nThree.");
        t.take(vec![partial(&["Four"], &[])]);
        assert_eq!(t.whole(), "One.\n\nTwo.\nThree. Four");
    }

    #[test]
    fn names_become_words() {
        assert_eq!(words_of("app/guest_worker.blood, app/keys.blood\nreadText.rs don't"), "app guest worker blood keys readText rs don't ");
        assert_eq!(words_of("हिन्दी-फ़ाइल.txt"), "हिन्दी फ़ाइल txt ");
        assert_eq!(words_of(""), "");
        assert!(words_of(&"ä".repeat(MOST)).len() <= MOST + 1);
    }
}

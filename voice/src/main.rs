//! Turns speech into text for the code editor Scarlet. Everything happens on this computer: there is no network here, no file is written, and
//! the sound is only ever in memory. What goes in and out is told in README.md.
//!
//! Four threads, so that none waits for another: one takes sound from the microphone, one reads what Scarlet says, one recognises, and the
//! first one watches over them and is the only one that answers.

mod json;
mod mic;
mod resample;
mod sound;
mod text;
mod wav;

use std::io::{BufRead, Write};
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Receiver, RecvTimeoutError, Sender, channel};
use std::sync::{Arc, OnceLock};
use std::time::{Duration, Instant};

use mic::Trouble;
use sound::{RATE, Sound, Why};
use text::Text;

/// A little less than 12 in a second.
const TICK: Duration = Duration::from_millis(85);
/// A microphone that gives nothing for so long is none.
const PATIENCE: Duration = Duration::from_secs(5);
/// Newer versions of Windows ask the person before a program may listen, and opening the microphone may wait for the answer. macOS asks too, and there
/// `mic::mac` itself knows how long that may take.
const PATIENCE_TO_OPEN: Duration = Duration::from_secs(if cfg!(windows) { 30 } else if cfg!(target_os = "macos") { 130 } else { 5 });
/// What was said just before "stop" is still on its way through the system.
const REST: Duration = Duration::from_millis(120);
/// So much sound without a new word, and nobody is speaking any more.
const QUIET: usize = 30 * RATE;
/// How much is recognised at once. After each piece there may be new text.
const ROUND: usize = RATE / 10;
/// A longer line isn't from Scarlet.
const LONGEST_LINE: usize = 1 << 20;

/// What the other threads tell the first one.
pub enum News {
    /// The system opened the microphone. Sound is still to come.
    Open,
    Listening,
    Stop,
    Text { sure: String, open: String },
    Done { text: String, why: Why },
    Trouble(Trouble),
}

struct Ask {
    model: PathBuf,
    vad: PathBuf,
    lang: String,
    threads: usize,
    wav: Option<PathBuf>,
    slowly: bool,
}

static START: OnceLock<Instant> = OnceLock::new();
static TIMES: AtomicBool = AtomicBool::new(false);
static LOADING: AtomicBool = AtomicBool::new(false);

fn main() {
    START.get_or_init(Instant::now);
    let args: Vec<_> = std::env::args_os().skip(1).collect();
    if args.len() == 1 && args[0] == "--version" {
        say("scarlet-voice 1");
        quit(0);
    }
    std::panic::set_hook(Box::new(|p| {
        // Only the place: the message of a mistake with text can hold a part of the text.
        if let Some(l) = p.location() {
            eprintln!("scarlet-voice: a mistake in {}:{}", l.file(), l.line());
        }
        give_up(&if LOADING.load(Ordering::Relaxed) { unreadable() } else { broken() });
    }));
    match read(&args) {
        Ok(ask) => watch(ask),
        Err(what) => give_up(&Trouble::new("other", &format!("The speech program was started in a wrong way: {what}."))),
    }
}

fn read(args: &[std::ffi::OsString]) -> Result<Ask, String> {
    let mut args = args.iter();
    if args.next().is_none_or(|a| a != "listen") {
        return Err("only --version and listen are known".into());
    }
    let (mut model, mut vad, mut lang, mut threads, mut wav, mut slowly) = (None, None, None, None, None, false);
    while let Some(a) = args.next() {
        let a = a.to_string_lossy();
        let mut value = || args.next().ok_or(format!("{a} needs something after it"));
        match &*a {
            "--model" => model = Some(PathBuf::from(value()?)),
            "--vad" => vad = Some(PathBuf::from(value()?)),
            "--lang" => lang = Some(value()?.to_string_lossy().into_owned()),
            "--threads" => threads = Some(value()?.to_string_lossy().parse::<usize>().ok().filter(|n| (1..=64).contains(n)).ok_or("--threads needs a number from 1 to 64")?),
            "--wav" => wav = Some(PathBuf::from(value()?)),
            "--real-time" => slowly = true,
            "--times" => TIMES.store(true, Ordering::Relaxed),
            _ => return Err(format!("{a} isn't known")),
        }
    }
    Ok(Ask {
        model: model.ok_or("--model is missing")?,
        vad: vad.ok_or("--vad is missing")?,
        lang: lang.ok_or("--lang is missing")?,
        threads: threads.unwrap_or_else(|| threads_for(std::thread::available_parallelism().map_or(2, usize::from))),
        wav,
        slowly,
    })
}

/// How many threads recognise. Half of what the system counts are often only second halves of a core, and the editor wants some too.
fn threads_for(cores: usize) -> usize {
    (cores / 2).clamp(2, 4).min(cores)
}

fn watch(ask: Ask) -> ! {
    let sound = Arc::new(Sound::default());
    let (tell, news) = channel();
    // The microphone first: what is said while the model loads waits in `sound`.
    let (wav, slowly) = (ask.wav.clone(), ask.slowly);
    start("microphone", &sound, &tell, move |sound, tell| {
        let end = match &wav {
            Some(file) => mic::play(file, slowly, sound, tell),
            None => mic::listen(sound, tell),
        };
        if let Err(t) = end {
            let _ = tell.send(News::Trouble(t));
        }
    });
    start("orders", &sound, &tell, obey);
    start("recognition", &sound, &tell, move |sound, tell| {
        let _ = tell.send(match recognise(&ask, sound, tell) {
            Ok((text, why)) => News::Done { text, why },
            Err(t) => News::Trouble(t),
        });
    });
    answer(&sound, &news)
}

/// Starts a thread. They are never waited for: the program ends with the last answer, whatever they are doing then. None of them ends before, because
/// a thread that ends in the same moment as the program can give it its own exit code, which is 0.
fn start(name: &str, sound: &Arc<Sound>, tell: &Sender<News>, work: impl FnOnce(&Sound, &Sender<News>) + Send + 'static) {
    let (sound, tell) = (Arc::clone(sound), tell.clone());
    // As much stack as a program's first thread has on Linux, for the recognition.
    let thread = std::thread::Builder::new().name(name.into()).stack_size(8 << 20).spawn(move || {
        work(&sound, &tell);
        loop {
            std::thread::park();
        }
    });
    if thread.is_err() {
        give_up(&broken());
    }
}

/// The first thread: tells Scarlet what the others found, and makes sure that there is an end.
fn answer(sound: &Sound, news: &Receiver<News>) -> ! {
    let began = Instant::now();
    // When it has to have given sound at last.
    let mut latest = began + PATIENCE_TO_OPEN;
    let (mut listening, mut stop) = (false, None::<Instant>);
    let (mut shown, mut next_level) = (0u8, began);
    loop {
        match news.recv_timeout(TICK.min(next_level.saturating_duration_since(Instant::now()))) {
            Ok(News::Open) => {
                time("microphone open");
                latest = Instant::now() + PATIENCE;
            }
            Ok(News::Listening) => {
                time("listening");
                listening = true;
                say(r#"{"is":"listening"}"#);
            }
            Ok(News::Text { sure, open }) => say(&line("text", &[("sure", &sure), ("open", &open)])),
            Ok(News::Stop) => stop = stop.or(Some(Instant::now())),
            Ok(News::Done { text, why }) => {
                time("done");
                say(&line("done", &[("text", text.trim()), ("why", why.word())]));
                quit(0);
            }
            // After a stop nobody cares any more that the microphone failed.
            Ok(News::Trouble(t)) if stop.is_some() && sound.heard().0 == 0 && t.what != "model" && t.what != "language" => nothing_said(),
            Ok(News::Trouble(t)) => give_up(&t),
            Err(RecvTimeoutError::Timeout) => {}
            // All the others are gone without a word. That can't happen, but waiting for them would be for ever.
            Err(RecvTimeoutError::Disconnected) => give_up(&broken()),
        }
        if sound.ended() {
            continue;
        }
        let (heard, last) = sound.heard();
        if let Some(t) = stop {
            if heard == 0 {
                nothing_said();
            }
            if t.elapsed() >= REST {
                sound.end(Why::Stop);
            }
        } else if heard == 0 && Instant::now() >= latest {
            give_up(&Trouble::new("no-microphone", "The microphone gives no sound: choose another one in the sound settings of the system."));
        } else if last.is_some_and(|t| t >= PATIENCE) {
            sound.end(Why::Lost);
        }
        if listening && Instant::now() >= next_level {
            next_level = Instant::now() + TICK;
            if let Some(new) = sound.level() {
                // Up at once, down step by step, as a needle would.
                let new = new.max((u16::from(shown) * 7 / 10) as u8);
                if new != shown {
                    shown = new;
                    say(&format!(r#"{{"is":"level","of":{new}}}"#));
                }
            }
        }
    }
}

fn nothing_said() -> ! {
    say(&line("done", &[("text", ""), ("why", Why::Stop.word())]));
    quit(0)
}

/// Reads what Scarlet says, a line at a time. Lines that make no sense are passed over.
fn obey(sound: &Sound, tell: &Sender<News>) {
    let mut input = std::io::stdin().lock();
    let (mut line, mut stopped) = (Vec::new(), false);
    loop {
        let piece = match input.fill_buf() {
            Ok(b) => b,
            Err(e) if e.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(_) => &[],
        };
        let over = piece.is_empty();
        let end = piece.iter().position(|&c| c == b'\n');
        let used = end.map_or(piece.len(), |i| i + 1);
        // One byte more than allowed marks a line that is too long; the rest of it is thrown away.
        let room = (LONGEST_LINE + 1).saturating_sub(line.len());
        line.extend_from_slice(&piece[..used.min(room)]);
        input.consume(used);
        if end.is_none() && !over {
            continue;
        }
        if line.len() <= LONGEST_LINE {
            for (name, value) in json::strings(String::from_utf8_lossy(&line).trim_start_matches('\u{feff}')).unwrap_or_default() {
                match (&*name, &*value) {
                    ("names", names) => sound.name(text::words_of(names)),
                    ("do", "stop") => {
                        stopped = true;
                        let _ = tell.send(News::Stop);
                    }
                    _ => {}
                }
            }
        }
        line.clear();
        if over {
            // Scarlet is gone or doesn't want it any more. After a stop it still waits for the answer, and the end of the line means nothing.
            if !stopped {
                quit(0);
            }
            return;
        }
    }
}

/// Loads the model and turns sound into text until it is over.
fn recognise(ask: &Ask, sound: &Sound, tell: &Sender<News>) -> Result<(String, Why), Trouble> {
    LOADING.store(true, Ordering::Relaxed);
    let mut models = tinyasr::Models::load_file(&ask.model, &ask.vad).map_err(|e| {
        eprintln!("scarlet-voice: {e}");
        unreadable()
    })?;
    models.set_threads(ask.threads);
    // Never let go: the program ends right after the last answer, and so the threads in it don't end before (see `start`).
    let models: &'static tinyasr::Models = Box::leak(Box::new(models));
    let mut session = tinyasr::Session::new(models, &ask.lang, Default::default()).map_err(|e| {
        eprintln!("scarlet-voice: {e}");
        Trouble::new("language", &format!("The speech files that are here don't know the language \"{}\".", ask.lang.chars().take(40).collect::<String>()))
    })?;
    LOADING.store(false, Ordering::Relaxed);
    time("model ready");
    let mut text = Text::default();
    let (mut at, mut last_word) = (0, 0);
    loop {
        let round = sound.take(ROUND);
        if let Some(names) = round.names {
            session.set_context(&[(&names, 1.0)], tinyasr::DEFAULT_CONTEXT_SCORE);
        }
        at += round.samples.len();
        if text.take(session.push(&round.samples)) {
            last_word = at;
            let _ = tell.send(News::Text { sure: text.sure.clone(), open: text.open.clone() });
        }
        // Counted in sound and not in time, so that a slow computer doesn't take its own waiting for silence.
        if at - last_word >= QUIET {
            sound.end(Why::Quiet);
            return Ok((finish(session, text), Why::Quiet));
        }
        if let Some(why) = round.end {
            return Ok((finish(session, text), why));
        }
    }
}

fn finish(mut session: tinyasr::Session, mut text: Text) -> String {
    text.take(session.finish());
    text.whole()
}

fn unreadable() -> Trouble {
    Trouble::new("model", "The speech files can't be read: download them again.")
}

fn broken() -> Trouble {
    Trouble::new("other", "The speech recognition stopped because of a mistake in it.")
}

fn line(is: &str, values: &[(&str, &str)]) -> String {
    let mut out = format!(r#"{{"is":"{is}""#);
    for (name, value) in values {
        out.push_str(&format!(r#","{name}":"#));
        json::write(&mut out, value);
    }
    out.push('}');
    out
}

fn say(line: &str) {
    let mut out = std::io::stdout().lock();
    // Nobody reads it any more: nobody wants it any more.
    if writeln!(out, "{line}").and_then(|()| out.flush()).is_err() {
        quit(0);
    }
}

fn give_up(t: &Trouble) -> ! {
    say(&line("trouble", &[("what", t.what), ("words", &t.words)]));
    quit(1)
}

/// How long something took since the start, if `--times` asks for it.
fn time(what: &str) {
    if let Some(start) = START.get().filter(|_| TIMES.load(Ordering::Relaxed)) {
        eprintln!("{what}: {} ms", start.elapsed().as_millis());
    }
}

/// Ends the program now. The microphone is closed by the system, and no library gets the chance to wait for something at the end.
fn quit(code: i32) -> ! {
    #[cfg(unix)]
    {
        unsafe extern "C" {
            fn _exit(code: i32) -> !;
        }
        // SAFETY: it takes any number and doesn't come back.
        unsafe { _exit(code) }
    }
    #[cfg(windows)]
    {
        #[link(name = "kernel32")]
        unsafe extern "system" {
            fn GetCurrentProcess() -> *mut std::ffi::c_void;
            fn TerminateProcess(process: *mut std::ffi::c_void, code: u32) -> i32;
        }
        // SAFETY: the process is this one.
        unsafe { TerminateProcess(GetCurrentProcess(), code as u32) };
        std::process::abort()
    }
    #[cfg(not(any(unix, windows)))]
    std::process::exit(code)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn asked(args: &[&str]) -> Result<Ask, String> {
        read(&args.iter().map(Into::into).collect::<Vec<_>>())
    }

    #[test]
    fn reads_how_it_was_started() {
        let a = asked(&["listen", "--model", "a b.tzf", "--vad", "v.onnx", "--lang", "hi-Deva", "--threads", "3", "--wav", "x.wav", "--real-time"]).unwrap();
        assert_eq!((a.model.to_str(), a.vad.to_str(), &*a.lang, a.threads, a.slowly), (Some("a b.tzf"), Some("v.onnx"), "hi-Deva", 3, true));
        for bad in [&[][..], &["speak"], &["listen"], &["listen", "--model"], &["listen", "--model", "m", "--vad", "v"], &["listen", "--threads", "0"], &["listen", "--what"]] {
            assert!(asked(bad).is_err(), "{bad:?}");
        }
    }

    #[test]
    fn two_to_four_threads() {
        assert_eq!([1, 2, 3, 4, 6, 8, 32].map(threads_for), [1, 2, 2, 2, 3, 4, 4]);
    }

    #[test]
    fn answers_are_one_line_of_json() {
        let l = line("text", &[("sure", "He said \"yes\".\n"), ("open", " Then")]);
        assert_eq!(l, r#"{"is":"text","sure":"He said \"yes\".\n","open":" Then"}"#);
        assert_eq!(json::strings(&l).unwrap().len(), 3);
    }
}

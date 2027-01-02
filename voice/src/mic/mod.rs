//! The microphone, or the file that takes its place in tests.

#[cfg(target_os = "linux")]
mod linux;
#[cfg(target_os = "macos")]
mod mac;
#[cfg(windows)]
mod windows;

use std::io::Read;
use std::path::Path;
use std::sync::mpsc::Sender;
use std::time::{Duration, Instant};

use crate::News;
use crate::resample::Resample;
use crate::sound::{RATE, Sound, Why};
use crate::wav;

/// Why there is no speech recognition today: a word for Scarlet and a sentence for the person.
#[derive(Debug, PartialEq)]
pub struct Trouble {
    pub what: &'static str,
    pub words: String,
}

impl Trouble {
    pub fn new(what: &'static str, words: &str) -> Trouble {
        Trouble { what, words: words.into() }
    }

    pub fn no_microphone() -> Trouble {
        Trouble::new("no-microphone", "No microphone was found: connect one, or choose one in the sound settings of the system.")
    }

    #[cfg(any(windows, target_os = "linux"))]
    fn busy() -> Trouble {
        Trouble::new("busy", "Another program is using the microphone and doesn't share it.")
    }
}

/// Opens the microphone and puts what it hears into `sound` until that is over. An error only if it never began; later it ends with `Why::Lost`.
pub fn listen(sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    #[cfg(target_os = "linux")]
    return linux::listen(sound, news);
    #[cfg(windows)]
    return windows::listen(sound, news);
    #[cfg(target_os = "macos")]
    return mac::listen(sound, news);
    #[cfg(not(any(target_os = "linux", target_os = "macos", windows)))]
    {
        let _ = (sound, news);
        Err(Trouble::new("no-microphone", "Speech works on Windows, Linux and a Mac only so far."))
    }
}

/// On its way from a microphone to the recognition: many channels become one, any rate becomes 16,000 a second.
struct Feed<'a> {
    sound: &'a Sound,
    news: &'a Sender<News>,
    resample: Resample,
    channels: usize,
    one: Vec<f32>,
    made: Vec<f32>,
    began: bool,
}

impl<'a> Feed<'a> {
    fn new(sound: &'a Sound, news: &'a Sender<News>, rate: u32, channels: usize) -> Feed<'a> {
        Feed { sound, news, resample: Resample::new(rate), channels, one: Vec::new(), made: Vec::new(), began: false }
    }

    /// The microphone is open, and sound has to come soon.
    #[cfg(any(windows, target_os = "linux", target_os = "macos"))]
    fn open(&self) {
        let _ = self.news.send(News::Open);
    }

    /// Takes 16 bit samples. False: it is over, close the microphone.
    #[cfg(any(windows, target_os = "linux", target_os = "macos"))]
    fn put(&mut self, pcm: &[i16]) -> bool {
        self.one.clear();
        self.one.extend(pcm.chunks_exact(self.channels).map(|f| f.iter().map(|&s| f32::from(s)).sum::<f32>() / (self.channels as f32 * 32_768.0)));
        self.send()
    }

    fn send(&mut self) -> bool {
        self.made.clear();
        self.resample.push(&self.one, &mut self.made);
        self.hand_over()
    }

    fn hand_over(&mut self) -> bool {
        if self.made.is_empty() {
            return !self.sound.ended();
        }
        let more = self.sound.put(&self.made);
        if !self.began {
            self.began = true;
            // Nobody there any more: the program is about to end anyway.
            let _ = self.news.send(News::Listening);
        }
        more
    }
}

/// A file instead of the microphone: as fast as it goes, or as slowly as somebody speaks.
pub fn play(file: &Path, slowly: bool, sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    let unreadable = || Trouble::new("other", "The sound file can't be read: it has to be a WAV file.");
    let mut bytes = Vec::new();
    // More than ten minutes of the largest kind never counts.
    std::fs::File::open(file).and_then(|f| f.take(1 << 30).read_to_end(&mut bytes)).map_err(|_| unreadable())?;
    let wav = wav::read(&bytes).ok_or_else(unreadable)?;
    drop(bytes);
    let mut feed = Feed::new(sound, news, wav.rate, 1);
    let start = Instant::now();
    let piece = (wav.rate / 20).max(1);
    for (i, x) in wav.samples.chunks(piece as usize).enumerate() {
        if slowly {
            // A microphone gives a piece when it is full.
            let due = Duration::from_secs_f64((i + 1) as f64 * f64::from(piece) / f64::from(wav.rate));
            std::thread::sleep(due.saturating_sub(start.elapsed()));
        }
        feed.one.clear();
        feed.one.extend_from_slice(x);
        if !feed.send() {
            return Ok(());
        }
    }
    feed.made.clear();
    feed.resample.finish(&mut feed.made);
    feed.hand_over();
    sound.end(Why::Stop);
    Ok(())
}

/// How much is read at once: 50 ms. Little enough for a lively level and a short way from the mouth to the text.
#[cfg(any(windows, target_os = "linux", target_os = "macos"))]
const fn piece(rate: u32) -> usize {
    rate as usize / 20
}

#[cfg(any(windows, target_os = "linux", target_os = "macos"))]
const WANTED: u32 = RATE as u32;

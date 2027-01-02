//! What was heard and not recognised yet. The microphone puts sound in, the recognition takes it out, and neither waits for the other.
//! The sound is only ever here, in memory.

use std::collections::VecDeque;
use std::sync::{Condvar, Mutex, MutexGuard};
use std::time::{Duration, Instant};

/// Samples in a second, everywhere behind the microphone.
pub const RATE: usize = 16_000;
/// Longer than this nobody dictates; a forgotten microphone is closed.
pub const LONGEST: usize = 600 * RATE;

/// Why listening ended.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Why {
    Stop,
    Quiet,
    Long,
    Lost,
}

impl Why {
    pub fn word(self) -> &'static str {
        match self {
            Why::Stop => "stop",
            Why::Quiet => "quiet",
            Why::Long => "long",
            Why::Lost => "lost",
        }
    }
}

#[derive(Default)]
struct Inside {
    waiting: VecDeque<f32>,
    /// All samples that ever came.
    heard: usize,
    last: Option<Instant>,
    /// Sum of squares, sum and number of samples since somebody asked for the level.
    squares: f64,
    sum: f64,
    count: usize,
    names: Option<String>,
    end: Option<Why>,
}

#[derive(Default)]
pub struct Sound {
    inside: Mutex<Inside>,
    more: Condvar,
}

/// What the recognition gets in one go.
pub struct Round {
    pub samples: Vec<f32>,
    pub names: Option<String>,
    /// Set once everything was taken and nothing comes any more.
    pub end: Option<Why>,
}

impl Sound {
    fn lock(&self) -> MutexGuard<'_, Inside> {
        self.inside.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Adds sound. False: it is over, close the microphone.
    pub fn put(&self, samples: &[f32]) -> bool {
        let mut i = self.lock();
        if i.end.is_some() {
            return false;
        }
        let room = LONGEST - i.heard;
        let samples = &samples[..samples.len().min(room)];
        i.waiting.extend(samples);
        i.heard += samples.len();
        i.last = Some(Instant::now());
        for &s in samples {
            i.squares += f64::from(s) * f64::from(s);
            i.sum += f64::from(s);
        }
        i.count += samples.len();
        if i.heard == LONGEST {
            i.end = Some(Why::Long);
        }
        self.more.notify_all();
        i.end.is_none()
    }

    /// Nothing more is taken from the microphone. What waits is still recognised. The first reason counts.
    pub fn end(&self, why: Why) {
        self.lock().end.get_or_insert(why);
        self.more.notify_all();
    }

    pub fn ended(&self) -> bool {
        self.lock().end.is_some()
    }

    /// How many samples came, and how long ago the last one did.
    pub fn heard(&self) -> (usize, Option<Duration>) {
        let i = self.lock();
        (i.heard, i.last.map(|t| t.elapsed()))
    }

    /// Words that may come up. New ones take the place of the old ones.
    pub fn name(&self, names: String) {
        self.lock().names = Some(names);
        self.more.notify_all();
    }

    /// The level since the last time somebody asked, 0 to 100. None: no sound came since.
    pub fn level(&self) -> Option<u8> {
        let mut i = self.lock();
        if i.count == 0 {
            return None;
        }
        let n = i.count as f64;
        // Without the part that doesn't swing: cheap microphones have a constant voltage in their sound.
        let power = i.squares / n - (i.sum / n).powi(2);
        (i.squares, i.sum, i.count) = (0.0, 0.0, 0);
        Some(level_of(power.max(0.0)))
    }

    /// Waits for sound, names or the end, and takes at most `most` samples.
    pub fn take(&self, most: usize) -> Round {
        let mut i = self.lock();
        while i.waiting.is_empty() && i.names.is_none() && i.end.is_none() {
            i = self.more.wait(i).unwrap_or_else(|e| e.into_inner());
        }
        let n = i.waiting.len().min(most);
        let samples = i.waiting.drain(..n).collect();
        let end = if i.waiting.is_empty() { i.end } else { None };
        Round { samples, names: i.names.take(), end }
    }
}

/// From the mean square of the sound to 0..100, by ear: a quiet room is 0, somebody who speaks is between 40 and 90.
fn level_of(power: f64) -> u8 {
    let db = 10.0 * (power + 1e-12).log10();
    ((db + 58.0) / 46.0 * 100.0).clamp(0.0, 100.0) as u8
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn takes_what_was_put_in_order_and_then_ends() {
        let s = Sound::default();
        assert!(s.put(&[1.0, 2.0, 3.0]));
        s.end(Why::Stop);
        s.end(Why::Lost);
        assert!(!s.put(&[4.0]), "nothing is taken after the end");
        let a = s.take(2);
        assert_eq!((a.samples, a.end), (vec![1.0, 2.0], None));
        let b = s.take(2);
        assert_eq!((b.samples, b.end), (vec![3.0], Some(Why::Stop)));
    }

    #[test]
    fn ends_by_itself_after_ten_minutes() {
        let s = Sound::default();
        let minute = vec![0.0; 60 * RATE];
        for _ in 0..9 {
            assert!(s.put(&minute));
        }
        assert!(!s.put(&vec![0.0; 61 * RATE]));
        assert!(s.ended());
        assert_eq!(s.heard().0, LONGEST);
        assert_eq!(s.take(usize::MAX).end, Some(Why::Long));
    }

    #[test]
    fn names_wake_the_recognition() {
        let s = Sound::default();
        s.name("old".into());
        s.name("main.blood".into());
        let r = s.take(10);
        assert_eq!((r.names.as_deref(), r.samples.len(), r.end), (Some("main.blood"), 0, None));
    }

    #[test]
    fn level_follows_the_ear() {
        let tone = |loud: f32| {
            let s = Sound::default();
            assert_eq!(s.level(), None);
            s.put(&(0..1600).map(|i| (i as f32 * 0.3).sin() * loud + 0.1).collect::<Vec<_>>());
            let l = s.level().unwrap();
            assert_eq!(s.level(), None, "asked for once");
            l
        };
        assert_eq!(tone(0.0), 0, "a constant voltage is no sound");
        assert_eq!(tone(0.0005), 0, "a quiet room");
        let (soft, normal, loud) = (tone(0.01), tone(0.1), tone(1.0));
        assert!((20..45).contains(&soft) && (60..85).contains(&normal) && loud == 100, "{soft} {normal} {loud}");
        // Ten times louder is the same step wherever it starts.
        assert!((i32::from(normal) - i32::from(soft) - 43).abs() <= 2);
    }
}

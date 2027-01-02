//! Linux: PulseAudio's simple library, which PipeWire answers too, or else ALSA. Both are looked for while the program runs, so that it starts
//! without them and can say what is missing.

use std::ffi::{CStr, c_char, c_int, c_long, c_uint, c_ulong, c_void};
use std::ptr::{null, null_mut};
use std::sync::mpsc::Sender;

use super::{Feed, Trouble, WANTED, piece};
use crate::News;
use crate::sound::{Sound, Why};

// In a library of its own before glibc 2.34.
#[link(name = "dl")]
unsafe extern "C" {
    fn dlopen(name: *const c_char, how: c_int) -> *mut c_void;
    fn dlsym(library: *mut c_void, name: *const c_char) -> *mut c_void;
}

const RTLD_NOW: c_int = 2;

/// The functions of a library, each with its type.
macro_rules! library {
    ($name:ident, $file:literal, { $($f:ident: fn($($a:ty),*) -> $r:ty),* $(,)? }) => {
        struct $name { $($f: unsafe extern "C" fn($($a),*) -> $r),* }

        impl $name {
            /// None: it isn't installed, or too old.
            fn load() -> Option<$name> {
                // SAFETY: the names end with a zero. The types are those of the library's header, and it is never unloaded.
                unsafe {
                    let library = dlopen($file.as_ptr(), RTLD_NOW);
                    if library.is_null() {
                        return None;
                    }
                    Some($name { $($f: {
                        let f = dlsym(library, concat!(stringify!($f), "\0").as_ptr().cast());
                        if f.is_null() {
                            return None;
                        }
                        std::mem::transmute::<*mut c_void, unsafe extern "C" fn($($a),*) -> $r>(f)
                    }),* })
                }
            }
        }
    };
}

/// pa_sample_spec
#[repr(C)]
struct Spec {
    format: c_int,
    rate: u32,
    channels: u8,
}

/// pa_buffer_attr
#[repr(C)]
struct Buffer {
    most: u32,
    target: u32,
    before: u32,
    least: u32,
    piece: u32,
}

const PA_SAMPLE_S16LE: c_int = 3;
const PA_STREAM_RECORD: c_int = 2;
const PA_ERR_ACCESS: c_int = 1;
const PA_ERR_BUSY: c_int = 26;

library!(Pulse, c"libpulse-simple.so.0", {
    pa_simple_new: fn(*const c_char, *const c_char, c_int, *const c_char, *const c_char, *const Spec, *const c_void, *const Buffer, *mut c_int) -> *mut c_void,
    pa_simple_read: fn(*mut c_void, *mut c_void, usize, *mut c_int) -> c_int,
    pa_simple_free: fn(*mut c_void) -> (),
});

library!(Alsa, c"libasound.so.2", {
    snd_pcm_open: fn(*mut *mut c_void, *const c_char, c_int, c_int) -> c_int,
    snd_pcm_set_params: fn(*mut c_void, c_int, c_int, c_uint, c_uint, c_int, c_uint) -> c_int,
    snd_pcm_start: fn(*mut c_void) -> c_int,
    snd_pcm_readi: fn(*mut c_void, *mut c_void, c_ulong) -> c_long,
    snd_pcm_recover: fn(*mut c_void, c_int, c_int) -> c_int,
    snd_pcm_close: fn(*mut c_void) -> c_int,
});

const SND_PCM_STREAM_CAPTURE: c_int = 1;
const SND_PCM_FORMAT_S16_LE: c_int = 2;
const SND_PCM_ACCESS_RW_INTERLEAVED: c_int = 3;
const EPERM: c_int = 1;
const EACCES: c_int = 13;
const EBUSY: c_int = 16;

const APP: &CStr = c"Scarlet";

pub fn listen(sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    let pulse = match Pulse::load().map(|l| pulse(&l, sound, news)) {
        Some(Err(t)) if t.what == "no-microphone" => Some(t),
        // It worked until the end, or it says something better than that there is none.
        Some(done) => return done,
        None => None,
    };
    // No sound server answers, or it knows no microphone.
    match Alsa::load() {
        Some(l) => alsa(&l, sound, news),
        None => Err(pulse.unwrap_or_else(|| {
            Trouble::new("no-microphone", "Scarlet can't reach a microphone, because libpulse-simple.so.0 and libasound.so.2 are both missing: on Ubuntu and Debian, install the package libpulse0.")
        })),
    }
}

fn not_allowed() -> Trouble {
    Trouble::new("not-allowed", "The system doesn't let Scarlet use the microphone.")
}

fn pulse(l: &Pulse, sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    let spec = Spec { format: PA_SAMPLE_S16LE, rate: WANTED, channels: 1 };
    let mut pcm = vec![0i16; piece(WANTED)];
    let size = pcm.len() * 2;
    // Without this the server hands out pieces of two seconds.
    let buffer = Buffer { most: u32::MAX, target: u32::MAX, before: u32::MAX, least: u32::MAX, piece: size as u32 };
    let mut error = 0;
    // SAFETY: the strings end with a zero, and everything that is pointed to lives through the call.
    let stream = unsafe { (l.pa_simple_new)(null(), APP.as_ptr(), PA_STREAM_RECORD, null(), c"Speech to text".as_ptr(), &spec, null(), &buffer, &mut error) };
    if stream.is_null() {
        return Err(match error {
            PA_ERR_ACCESS => not_allowed(),
            PA_ERR_BUSY => Trouble::busy(),
            _ => Trouble::no_microphone(),
        });
    }
    let mut feed = Feed::new(sound, news, WANTED, 1);
    feed.open();
    loop {
        // SAFETY: `pcm` has room for `size` bytes, and the stream is open.
        if unsafe { (l.pa_simple_read)(stream, pcm.as_mut_ptr().cast(), size, &mut error) } < 0 {
            sound.end(Why::Lost);
            break;
        }
        if !feed.put(&pcm) {
            break;
        }
    }
    // SAFETY: open until here, and not used after.
    unsafe { (l.pa_simple_free)(stream) };
    Ok(())
}

fn alsa(l: &Alsa, sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    let trouble = |error: c_int| match -error {
        EBUSY => Trouble::busy(),
        EACCES | EPERM => not_allowed(),
        _ => Trouble::no_microphone(),
    };
    let mut pcm = null_mut();
    // SAFETY: `pcm` takes the handle; the name ends with a zero.
    let error = unsafe { (l.snd_pcm_open)(&mut pcm, c"default".as_ptr(), SND_PCM_STREAM_CAPTURE, 0) };
    if error < 0 {
        return Err(trouble(error));
    }
    // ALSA changes the rate itself if the card has another one; the others are for the rare setup where it may not.
    let mut error = 0;
    let form = [(WANTED, 1), (48_000, 1), (48_000, 2), (44_100, 2)].into_iter().find(|&(rate, channels)| {
        // SAFETY: the handle is open. Half a second of room.
        error = unsafe { (l.snd_pcm_set_params)(pcm, SND_PCM_FORMAT_S16_LE, SND_PCM_ACCESS_RW_INTERLEAVED, channels, rate, 1, 500_000) };
        error >= 0
    });
    let Some((rate, channels)) = form else {
        // SAFETY: open until here, and not used after.
        unsafe { (l.snd_pcm_close)(pcm) };
        return Err(trouble(error));
    };
    let frames = piece(rate);
    let mut samples = vec![0i16; frames * channels as usize];
    let mut feed = Feed::new(sound, news, rate, channels as usize);
    // SAFETY: the handle is open. Small pieces don't start it by themselves.
    unsafe { (l.snd_pcm_start)(pcm) };
    feed.open();
    loop {
        // SAFETY: `samples` has room for `frames` frames, and the handle is open.
        let n = unsafe { (l.snd_pcm_readi)(pcm, samples.as_mut_ptr().cast(), frames as c_ulong) };
        if n < 0 {
            // Too slow once, or back from sleep: it goes on. Anything else: the microphone is gone.
            // SAFETY: as above.
            if unsafe { (l.snd_pcm_recover)(pcm, n as c_int, 1) } < 0 || unsafe { (l.snd_pcm_start)(pcm) } < 0 {
                sound.end(Why::Lost);
                break;
            }
            if sound.ended() {
                break;
            }
        } else if !feed.put(&samples[..n as usize * channels as usize]) {
            break;
        }
    }
    // SAFETY: open until here, and not used after.
    unsafe { (l.snd_pcm_close)(pcm) };
    Ok(())
}

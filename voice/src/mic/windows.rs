//! Windows: `waveIn`, the oldest and simplest way to a microphone, which every Windows has and which changes the rate by itself.

use std::ffi::c_void;
use std::mem::size_of;
use std::ptr::{null, null_mut};
use std::sync::mpsc::Sender;

use super::{Feed, Trouble, WANTED, piece};
use crate::News;
use crate::sound::{Sound, Why};

/// WAVEFORMATEX
#[repr(C, packed)]
struct Form {
    kind: u16,
    channels: u16,
    rate: u32,
    bytes_a_second: u32,
    frame: u16,
    bits: u16,
    more: u16,
}

/// WAVEHDR
#[repr(C)]
struct Header {
    data: *mut i16,
    size: u32,
    recorded: u32,
    user: usize,
    flags: u32,
    loops: u32,
    next: *mut c_void,
    reserved: usize,
}

const WAVE_MAPPER: u32 = u32::MAX;
const CALLBACK_EVENT: u32 = 0x5_0000;
const WHDR_DONE: u32 = 1;
const MMSYSERR_BADDEVICEID: u32 = 2;
const MMSYSERR_ALLOCATED: u32 = 4;
const MMSYSERR_NODRIVER: u32 = 6;

#[link(name = "winmm")]
unsafe extern "system" {
    fn waveInGetNumDevs() -> u32;
    fn waveInOpen(wave: *mut *mut c_void, device: u32, form: *const Form, call: usize, user: usize, how: u32) -> u32;
    fn waveInPrepareHeader(wave: *mut c_void, header: *mut Header, size: u32) -> u32;
    fn waveInUnprepareHeader(wave: *mut c_void, header: *mut Header, size: u32) -> u32;
    fn waveInAddBuffer(wave: *mut c_void, header: *mut Header, size: u32) -> u32;
    fn waveInStart(wave: *mut c_void) -> u32;
    fn waveInReset(wave: *mut c_void) -> u32;
    fn waveInClose(wave: *mut c_void) -> u32;
}

#[link(name = "kernel32")]
unsafe extern "system" {
    fn CreateEventW(security: *const c_void, by_hand: i32, set: i32, name: *const u16) -> *mut c_void;
    fn WaitForSingleObject(event: *mut c_void, milliseconds: u32) -> u32;
    fn CloseHandle(event: *mut c_void) -> i32;
}

#[link(name = "advapi32")]
unsafe extern "system" {
    fn RegGetValueW(root: isize, path: *const u16, name: *const u16, kinds: u32, kind: *mut u32, data: *mut c_void, size: *mut u32) -> i32;
}

const HKEY_CURRENT_USER: isize = 0x8000_0001_u32 as i32 as isize;
const HKEY_LOCAL_MACHINE: isize = 0x8000_0002_u32 as i32 as isize;
const RRF_RT_REG_SZ: u32 = 2;

const CONSENT: &str = r"Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone";

/// Pieces that wait to be filled: a second in all, so that a busy computer loses nothing.
const PIECES: usize = 20;

fn wide(s: &str) -> Vec<u16> {
    s.encode_utf16().chain([0]).collect()
}

fn says_deny(root: isize, path: &str) -> bool {
    let mut text = [0u16; 16];
    let mut size = size_of::<[u16; 16]>() as u32;
    // SAFETY: both strings end with a zero, and `size` is the room in `text`.
    let error = unsafe { RegGetValueW(root, wide(path).as_ptr(), wide("Value").as_ptr(), RRF_RT_REG_SZ, null_mut(), text.as_mut_ptr().cast(), &mut size) };
    error == 0 && String::from_utf16_lossy(&text).trim_end_matches('\0').eq_ignore_ascii_case("deny")
}

/// Whether the settings for privacy forbid it. Windows may open the microphone all the same and give nothing but silence.
fn forbidden() -> bool {
    let desktop = format!(r"{CONSENT}\NonPackaged");
    // Newer ones have a switch for each program, under its path with other strokes.
    let own = std::env::current_exe().ok().map(|p| format!(r"{desktop}\{}", p.to_string_lossy().trim_start_matches(r"\\?\").replace('\\', "#")));
    // The whole computer, all programs of the person, all that aren't from the Store, and this one.
    says_deny(HKEY_LOCAL_MACHINE, CONSENT) || says_deny(HKEY_CURRENT_USER, CONSENT) || says_deny(HKEY_CURRENT_USER, &desktop) || own.is_some_and(|own| says_deny(HKEY_CURRENT_USER, &own))
}

fn not_allowed() -> Trouble {
    Trouble::new("not-allowed", "Windows doesn't let desktop apps use the microphone: switch it on in the Settings under Privacy & security, Microphone.")
}

/// An open microphone. Closes itself.
struct Wave {
    wave: *mut c_void,
    event: *mut c_void,
}

impl Drop for Wave {
    fn drop(&mut self) {
        // SAFETY: both are open, and nothing uses them after this. Null is refused without harm.
        unsafe {
            if !self.wave.is_null() {
                waveInClose(self.wave);
            }
            CloseHandle(self.event);
        }
    }
}

pub fn listen(sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    // SAFETY: no arguments.
    if unsafe { waveInGetNumDevs() } == 0 {
        return Err(Trouble::no_microphone());
    }
    if forbidden() {
        return Err(not_allowed());
    }
    // SAFETY: an event of its own, without a name.
    let mut wave = Wave { wave: null_mut(), event: unsafe { CreateEventW(null(), 0, 0, null()) } };
    let mut error = 0;
    let form = [(WANTED, 1u16), (48_000, 1), (48_000, 2), (44_100, 2)].into_iter().find(|&(rate, channels)| {
        let form = Form { kind: 1, channels, rate, bytes_a_second: rate * u32::from(channels) * 2, frame: channels * 2, bits: 16, more: 0 };
        // SAFETY: `form` lives through the call; the event lives as long as the microphone is open.
        error = unsafe { waveInOpen(&mut wave.wave, WAVE_MAPPER, &form, wave.event as usize, 0, CALLBACK_EVENT) };
        error == 0
    });
    let Some((rate, channels)) = form else {
        wave.wave = null_mut();
        return Err(match error {
            MMSYSERR_ALLOCATED => Trouble::busy(),
            MMSYSERR_BADDEVICEID | MMSYSERR_NODRIVER => Trouble::no_microphone(),
            // The person may have been asked just now.
            _ if forbidden() => not_allowed(),
            _ => Trouble::new("other", &format!("Windows can't open the microphone (error {error}).")),
        });
    };
    record(&wave, rate, usize::from(channels), sound, news)
}

fn record(wave: &Wave, rate: u32, channels: usize, sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    const HEADER: u32 = size_of::<Header>() as u32;
    let length = piece(rate) * channels;
    let mut room = vec![0i16; length * PIECES];
    // Windows writes into both until they are given back, so from here on they are only touched through these pointers.
    let room = room.as_mut_ptr();
    let mut headers: Vec<Header> = (0..PIECES)
        // SAFETY: inside of `room`.
        .map(|i| Header { data: unsafe { room.add(i * length) }, size: length as u32 * 2, recorded: 0, user: 0, flags: 0, loops: 0, next: null_mut(), reserved: 0 })
        .collect();
    let headers = headers.as_mut_ptr();
    // SAFETY: the headers and their room stay where they are until the end of this function, where Windows has given all of them back.
    let hand_out = |i: usize| unsafe { waveInAddBuffer(wave.wave, headers.add(i), HEADER) == 0 };
    // SAFETY: as above.
    let ready = (0..PIECES).all(|i| unsafe { waveInPrepareHeader(wave.wave, headers.add(i), HEADER) == 0 } && hand_out(i)) && unsafe { waveInStart(wave.wave) } == 0;
    let mut feed = Feed::new(sound, news, rate, channels);
    feed.open();
    let mut next = 0;
    'open: while ready && !sound.ended() {
        // SAFETY: the event is open. The time limit is for a microphone that gives nothing any more.
        unsafe { WaitForSingleObject(wave.event, 100) };
        for _ in 0..PIECES {
            // SAFETY: Windows sets the flag when it is done with a piece; only then it is read.
            let (flags, recorded) = unsafe { ((&raw const (*headers.add(next)).flags).read_volatile(), (&raw const (*headers.add(next)).recorded).read_volatile()) };
            if flags & WHDR_DONE == 0 {
                break;
            }
            // SAFETY: that much of this piece was written, and Windows doesn't touch it until it is handed out again.
            let more = feed.put(unsafe { std::slice::from_raw_parts(room.add(next * length), (recorded as usize / 2).min(length)) });
            if !more {
                break 'open;
            }
            if !hand_out(next) {
                sound.end(Why::Lost);
                break 'open;
            }
            next = (next + 1) % PIECES;
        }
    }
    // SAFETY: `waveInReset` gives all pieces back, and only then they are let go.
    unsafe {
        waveInReset(wave.wave);
        for i in 0..PIECES {
            waveInUnprepareHeader(wave.wave, headers.add(i), HEADER);
        }
    }
    if ready { Ok(()) } else { Err(Trouble::new("other", "Windows opened the microphone, but can't record with it.")) }
}

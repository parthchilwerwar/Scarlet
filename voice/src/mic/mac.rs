//! A Mac: an audio queue, which every macOS has and which changes the rate by itself. Before that macOS asks the person, and shows them the
//! name of the program that started this one: Scarlet's.

use std::ffi::{c_char, c_void};
use std::mem::size_of;
use std::ptr::{null, null_mut};
use std::sync::mpsc::{self, RecvTimeoutError, Sender, SyncSender};
use std::time::{Duration, Instant};

use super::{Feed, Trouble, WANTED, piece};
use crate::News;
use crate::sound::{Sound, Why};

/// AudioStreamBasicDescription
#[repr(C)]
struct Form {
    rate: f64,
    kind: u32,
    flags: u32,
    bytes_a_packet: u32,
    frames_a_packet: u32,
    bytes_a_frame: u32,
    channels: u32,
    bits: u32,
    reserved: u32,
}

/// AudioQueueBuffer, as far as we read it.
#[repr(C)]
struct Buffer {
    room: u32,
    data: *const i16,
    size: u32,
}

type Filled = extern "C" fn(*mut c_void, *mut c_void, *mut Buffer, *const c_void, u32, *const c_void);

#[link(name = "AudioToolbox", kind = "framework")]
unsafe extern "C" {
    fn AudioQueueNewInput(form: *const Form, call: Filled, user: *mut c_void, run_loop: *const c_void, mode: *const c_void, flags: u32, queue: *mut *mut c_void) -> i32;
    fn AudioQueueAllocateBuffer(queue: *mut c_void, size: u32, buffer: *mut *mut Buffer) -> i32;
    fn AudioQueueEnqueueBuffer(queue: *mut c_void, buffer: *mut Buffer, packets: u32, descriptions: *const c_void) -> i32;
    fn AudioQueueStart(queue: *mut c_void, when: *const c_void) -> i32;
    fn AudioQueueDispose(queue: *mut c_void, now: u8) -> i32;
}

#[link(name = "CoreAudio", kind = "framework")]
unsafe extern "C" {
    fn AudioObjectGetPropertyData(object: u32, address: *const [u32; 3], qualifier_size: u32, qualifier: *const c_void, size: *mut u32, data: *mut c_void) -> i32;
}

#[link(name = "AVFoundation", kind = "framework")]
unsafe extern "C" {
    static AVMediaTypeAudio: *const c_void;
}

#[link(name = "objc")]
unsafe extern "C" {
    fn objc_getClass(name: *const c_char) -> *const c_void;
    fn sel_registerName(name: *const c_char) -> *const c_void;
    fn objc_msgSend();
    static _NSConcreteGlobalBlock: [*const c_void; 32];
}

/// Pieces that wait to be filled: a second in all, so that a busy computer loses nothing.
const PIECES: usize = 20;
/// How long the person may think about the question of macOS.
const TO_ANSWER: Duration = Duration::from_secs(120);

fn four(name: &[u8; 4]) -> u32 {
    u32::from_be_bytes(*name)
}

/// Whether there is any microphone.
fn is_there() -> bool {
    let (mut device, mut size) = (0u32, size_of::<u32>() as u32);
    // The system's own object, and its input for whoever doesn't choose one.
    let address = [four(b"dIn "), four(b"glob"), 0];
    // SAFETY: `size` is the room in `device`.
    let error = unsafe { AudioObjectGetPropertyData(1, &address, 0, null(), &mut size, (&raw mut device).cast()) };
    error == 0 && device != 0
}

#[derive(PartialEq)]
enum May {
    Yes,
    No,
    /// Nobody was asked yet.
    Open,
}

fn may() -> May {
    // SAFETY: a method of this class that takes one string and gives a number, called in the way that the compiler of Apple calls it.
    let status = unsafe {
        let send: unsafe extern "C" fn(*const c_void, *const c_void, *const c_void) -> isize = std::mem::transmute(objc_msgSend as unsafe extern "C" fn());
        send(objc_getClass(c"AVCaptureDevice".as_ptr()), sel_registerName(c"authorizationStatusForMediaType:".as_ptr()), AVMediaTypeAudio)
    };
    match status {
        0 => May::Open,
        3 => May::Yes,
        _ => May::No,
    }
}

/// A block of Apple's C that takes nothing from around it.
#[repr(C)]
struct Block {
    isa: *const c_void,
    flags: i32,
    reserved: i32,
    call: extern "C" fn(*const Block, i8),
    about: *const [usize; 2],
}
// SAFETY: it never changes.
unsafe impl Sync for Block {}

extern "C" fn answered(_: *const Block, _: i8) {}
static ABOUT: [usize; 2] = [0, size_of::<Block>()];
static ANSWERED: Block = Block { isa: (&raw const _NSConcreteGlobalBlock).cast(), flags: 1 << 28, reserved: 0, call: answered, about: &raw const ABOUT };

/// Has macOS ask the person. The answer is looked for with `may`.
fn ask() {
    // SAFETY: as above, with a string and a block, which lives as long as the program.
    unsafe {
        let send: unsafe extern "C" fn(*const c_void, *const c_void, *const c_void, *const Block) = std::mem::transmute(objc_msgSend as unsafe extern "C" fn());
        send(objc_getClass(c"AVCaptureDevice".as_ptr()), sel_registerName(c"requestAccessForMediaType:completionHandler:".as_ptr()), AVMediaTypeAudio, &raw const ANSWERED);
    }
}

fn not_allowed() -> Trouble {
    Trouble::new("not-allowed", "macOS doesn't let Scarlet use the microphone: switch it on in the System Settings under Privacy & Security, Microphone.")
}

/// An open microphone. Closes itself; after that nobody calls `filled` any more.
struct Queue(*mut c_void);

impl Drop for Queue {
    fn drop(&mut self) {
        // SAFETY: it is open, and nothing uses it after this.
        unsafe { AudioQueueDispose(self.0, 1) };
    }
}

/// On a thread of the system's.
extern "C" fn filled(user: *mut c_void, queue: *mut c_void, buffer: *mut Buffer, _: *const c_void, _: u32, _: *const c_void) {
    // SAFETY: `user` is the sender in `listen`, which outlives the queue, and the buffer is ours until it is handed out again.
    unsafe {
        let to = &*user.cast::<SyncSender<Vec<i16>>>();
        let b = &*buffer;
        // With nobody to take it the sound is dropped: waiting here would hold up the system.
        let _ = to.try_send(std::slice::from_raw_parts(b.data, b.size as usize / 2).to_vec());
        AudioQueueEnqueueBuffer(queue, buffer, 0, null());
    }
}

pub fn listen(sound: &Sound, news: &Sender<News>) -> Result<(), Trouble> {
    if !is_there() {
        return Err(Trouble::no_microphone());
    }
    if may() == May::Open {
        ask();
        let asked = Instant::now();
        while may() == May::Open && asked.elapsed() < TO_ANSWER {
            if sound.ended() {
                return Ok(());
            }
            std::thread::sleep(Duration::from_millis(50));
        }
    }
    // macOS would open the microphone all the same, and give nothing but silence.
    if may() != May::Yes {
        return Err(not_allowed());
    }
    // A few seconds: the recognition may still be loading, but what was heard is taken out at once.
    let (mut to, from) = mpsc::sync_channel::<Vec<i16>>(200);
    // Signed whole numbers, without gaps.
    let form = Form { rate: f64::from(WANTED), kind: four(b"lpcm"), flags: 4 | 8, bytes_a_packet: 2, frames_a_packet: 1, bytes_a_frame: 2, channels: 1, bits: 16, reserved: 0 };
    let mut queue = null_mut();
    // SAFETY: `form` lives through the call, and `to` is declared before the queue, so it goes after it.
    let error = unsafe { AudioQueueNewInput(&form, filled, (&raw mut to).cast(), null(), null(), 0, &mut queue) };
    if error != 0 {
        return Err(Trouble::new("other", &format!("macOS can't open the microphone (error {error}).")));
    }
    let queue = Queue(queue);
    let size = piece(WANTED) as u32 * 2;
    let ready = (0..PIECES).all(|_| {
        let mut buffer = null_mut();
        // SAFETY: the queue is open and owns its buffers.
        unsafe { AudioQueueAllocateBuffer(queue.0, size, &mut buffer) == 0 && AudioQueueEnqueueBuffer(queue.0, buffer, 0, null()) == 0 }
    });
    // SAFETY: as above.
    let error = if ready { unsafe { AudioQueueStart(queue.0, null()) } } else { -1 };
    if error != 0 {
        return Err(if is_there() { Trouble::new("other", &format!("macOS opened the microphone, but can't record with it (error {error}).")) } else { Trouble::no_microphone() });
    }
    let mut feed = Feed::new(sound, news, WANTED, 1);
    feed.open();
    while !sound.ended() {
        match from.recv_timeout(Duration::from_millis(100)) {
            Ok(pcm) => {
                if !feed.put(&pcm) {
                    break;
                }
            }
            Err(RecvTimeoutError::Timeout) => {
                // The last one was pulled out.
                if !is_there() {
                    sound.end(Why::Lost);
                }
            }
            Err(RecvTimeoutError::Disconnected) => break,
        }
    }
    drop(queue);
    Ok(())
}

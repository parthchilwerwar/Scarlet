//! Reads WAV files: 8, 16, 24 and 32 bit whole numbers, 32 and 64 bit float, any rate, any number of channels (they are mixed into one).

/// The sound of a file: its rate and its samples, -1 to 1.
#[derive(Debug, PartialEq)]
pub struct Wav {
    pub rate: u32,
    pub samples: Vec<f32>,
}

fn u16_at(b: &[u8], at: usize) -> Option<u16> {
    Some(u16::from_le_bytes(b.get(at..at + 2)?.try_into().ok()?))
}

fn u32_at(b: &[u8], at: usize) -> Option<u32> {
    Some(u32::from_le_bytes(b.get(at..at + 4)?.try_into().ok()?))
}

/// None: not a WAV file, or a kind of it that isn't known here. A file that is cut off gives what is there.
pub fn read(b: &[u8]) -> Option<Wav> {
    if b.get(..4)? != b"RIFF" || b.get(8..12)? != b"WAVE" {
        return None;
    }
    let mut form = None;
    let mut at = 12;
    while let Some(size) = u32_at(b, at + 4) {
        let (name, body) = (&b[at..at + 4], at + 8);
        let size = size as usize;
        // A program that writes into a pipe doesn't know the size and leaves something huge: then it is the rest of the file.
        let end = body.saturating_add(size).min(b.len());
        if name == b"fmt " {
            let mut kind = u16_at(b, body)?;
            if kind == 0xFFFE {
                kind = u16_at(b, body + 24)?;
            }
            form = Some((kind, u16_at(b, body + 2)?, u32_at(b, body + 4)?, u16_at(b, body + 14)?));
        } else if name == b"data" {
            let (kind, channels, rate, bits) = form?;
            return samples(&b[body..end], kind, bits, usize::from(channels)).filter(|_| (1_000..=768_000).contains(&rate)).map(|samples| Wav { rate, samples });
        }
        at = end + (size & 1);
    }
    None
}

fn samples(b: &[u8], kind: u16, bits: u16, channels: usize) -> Option<Vec<f32>> {
    let one: fn(&[u8]) -> f32 = match (kind, bits) {
        (1, 8) => |s| (f32::from(s[0]) - 128.0) / 128.0,
        (1, 16) => |s| f32::from(i16::from_le_bytes([s[0], s[1]])) / 32_768.0,
        (1, 24) => |s| i32::from_le_bytes([0, s[0], s[1], s[2]]) as f32 / 2_147_483_648.0,
        (1, 32) => |s| i32::from_le_bytes([s[0], s[1], s[2], s[3]]) as f32 / 2_147_483_648.0,
        (3, 32) => |s| tame(f32::from_le_bytes([s[0], s[1], s[2], s[3]])),
        (3, 64) => |s| tame(f64::from_le_bytes([s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]]) as f32),
        _ => return None,
    };
    if !(1..=64).contains(&channels) {
        return None;
    }
    let wide = usize::from(bits / 8);
    Some(b.chunks_exact(wide * channels).map(|f| f.chunks_exact(wide).map(one).sum::<f32>() / channels as f32).collect())
}

/// A float file can hold anything; the recognition wants numbers from -1 to 1.
fn tame(s: f32) -> f32 {
    if s.is_finite() { s.clamp(-1.0, 1.0) } else { 0.0 }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(kind: u16, channels: u16, rate: u32, bits: u16, data: &[u8]) -> Vec<u8> {
        let mut b = b"RIFF\0\0\0\0WAVEfmt \x10\0\0\0".to_vec();
        b.extend(kind.to_le_bytes());
        b.extend(channels.to_le_bytes());
        b.extend(rate.to_le_bytes());
        b.extend((rate * u32::from(channels * bits / 8)).to_le_bytes());
        b.extend((channels * bits / 8).to_le_bytes());
        b.extend(bits.to_le_bytes());
        // Something nobody asked for, of an odd length.
        b.extend(b"LIST\x03\0\0\0abc\0data");
        b.extend((data.len() as u32).to_le_bytes());
        b.extend(data);
        b
    }

    #[test]
    fn reads_16_bit_in_stereo() {
        let data: Vec<u8> = [16_384i16, 0, -32_768, -32_768].iter().flat_map(|s| s.to_le_bytes()).collect();
        assert_eq!(read(&file(1, 2, 44_100, 16, &data)), Some(Wav { rate: 44_100, samples: vec![0.25, -1.0] }));
    }

    #[test]
    fn reads_the_other_kinds() {
        assert_eq!(read(&file(1, 1, 8_000, 8, &[128, 0, 192])).unwrap().samples, [0.0, -1.0, 0.5]);
        assert_eq!(read(&file(1, 1, 8_000, 24, &[0, 0, 0x40, 0, 0, 0x80])).unwrap().samples, [0.5, -1.0]);
        assert_eq!(read(&file(1, 1, 8_000, 32, &[0, 0, 0, 0x40])).unwrap().samples, [0.5]);
        let data: Vec<u8> = [0.5f32, f32::NAN, 7.0].iter().flat_map(|s| s.to_le_bytes()).collect();
        assert_eq!(read(&file(3, 1, 16_000, 32, &data)).unwrap().samples, [0.5, 0.0, 1.0]);
        assert_eq!(read(&file(3, 1, 16_000, 64, &0.25f64.to_le_bytes())).unwrap().samples, [0.25]);
    }

    #[test]
    fn reads_the_long_header() {
        let mut b = b"RIFF\0\0\0\0WAVEfmt \x28\0\0\0\xfe\xff\x01\0\x80\x3e\0\0\0\x7d\0\0\x02\0\x10\0\x16\0\x10\0\x04\0\0\0\x01\0".to_vec();
        b.extend(b"\0\0\0\0\x10\0\x80\0\0\xaa\0\x38\x9b\x71data\x02\0\0\0\0\x40");
        assert_eq!(read(&b), Some(Wav { rate: 16_000, samples: vec![0.5] }));
    }

    #[test]
    fn nothing_and_half_of_something() {
        assert_eq!(read(b""), None);
        assert_eq!(read(b"RIFF"), None);
        assert_eq!(read(&[7; 500]), None);
        let whole = file(1, 1, 16_000, 16, &[0, 64, 0, 64]);
        assert_eq!(read(&file(1, 1, 16_000, 16, &[])).unwrap().samples, []);
        assert_eq!(read(&whole[..whole.len() - 1]).unwrap().samples, [0.5]);
        for n in 0..whole.len() {
            read(&whole[..n]);
        }
        // The size that a pipe gets, and sizes that lie.
        let mut endless = whole.clone();
        let at = endless.len() - 8;
        endless[at..at + 4].copy_from_slice(&[0xff; 4]);
        assert_eq!(read(&endless).unwrap().samples, [0.5, 0.5]);
        for (kind, channels, rate, bits) in [(1, 0, 16_000, 16), (1, 1, 0, 16), (1, 1, 16_000, 0), (1, 1, 16_000, 12), (85, 1, 16_000, 16), (3, 1, 16_000, 16)] {
            assert_eq!(read(&file(kind, channels, rate, bits, &[1, 2, 3, 4])), None, "{kind} {channels} {rate} {bits}");
        }
    }
}

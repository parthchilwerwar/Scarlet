//! Turns sound of any rate into 16,000 samples a second, piece by piece as it comes.
//!
//! Each new sample is a weighted sum of the old ones around its place (a windowed sinc). Going down, what the new rate can't hold is taken out
//! first, or it would come back as noise.

use crate::sound::RATE;

/// Zero crossings of the sinc on each side. More are sharper and slower.
const WINGS: usize = 24;
/// Places in the table between two zero crossings; what lies between two of them is a straight line.
const FINE: usize = 256;

pub struct Resample {
    from: u64,
    /// The next sample to make.
    next: u64,
    /// Old samples that are still needed, and the place of the first one.
    old: Vec<f32>,
    first: u64,
    table: Vec<f32>,
    /// Old samples on each side that count.
    reach: u64,
    /// How much lower the limit is than the old rate allows, at most 1.
    cut: f64,
}

impl Resample {
    pub fn new(from: u32) -> Resample {
        // A little below half of the lower rate, so that the slope of the filter lies under it.
        let cut = (RATE as f64 / f64::from(from)).min(1.0) * 0.94;
        let n = WINGS * FINE;
        let table = (0..=n + 1)
            .map(|i| {
                let x = i as f64 / FINE as f64;
                let sinc = if i == 0 { 1.0 } else { (std::f64::consts::PI * x).sin() / (std::f64::consts::PI * x) };
                let w = std::f64::consts::PI * (x / WINGS as f64).min(1.0);
                // Blackman's window.
                (sinc * (0.42 + 0.5 * w.cos() + 0.08 * (2.0 * w).cos())) as f32
            })
            .collect();
        let reach = (WINGS as f64 / cut).ceil() as u64;
        // Silence before the first sample, so that the first new one has neighbours too.
        Resample { from: u64::from(from), next: 0, old: vec![0.0; reach as usize], first: 0, table, reach, cut }
    }

    /// Takes old samples and adds the new ones that can be made from them.
    pub fn push(&mut self, x: &[f32], out: &mut Vec<f32>) {
        if self.from == RATE as u64 {
            out.extend_from_slice(x);
            return;
        }
        self.old.extend_from_slice(x);
        loop {
            // Places count from the silence on, so the first real sample is at `reach`.
            let whole = self.next * self.from / RATE as u64 + self.reach;
            let part = (self.next * self.from % RATE as u64) as f64 / RATE as f64;
            let from = (whole - self.reach - self.first) as usize;
            let to = from + 2 * self.reach as usize + 1;
            if to > self.old.len() {
                break;
            }
            let mut sum = 0.0;
            for (i, s) in self.old[from..to].iter().enumerate() {
                let far = (i as f64 - self.reach as f64 - part).abs() * self.cut * FINE as f64;
                let k = far as usize;
                if k < WINGS * FINE {
                    let (a, b) = (self.table[k], self.table[k + 1]);
                    sum += s * (a + (b - a) * (far - k as f64) as f32);
                }
            }
            out.push(sum * self.cut as f32);
            self.next += 1;
        }
        let needed = self.next * self.from / RATE as u64;
        let gone = ((needed - self.first) as usize).min(self.old.len());
        self.old.drain(..gone);
        self.first += gone as u64;
    }

    /// The last new samples, which would have waited for old ones after them.
    pub fn finish(&mut self, out: &mut Vec<f32>) {
        if self.from != RATE as u64 {
            self.push(&vec![0.0; self.reach as usize], out);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn all(rate: u32, x: &[f32], piece: usize) -> Vec<f32> {
        let (mut r, mut out) = (Resample::new(rate), Vec::new());
        for p in x.chunks(piece) {
            r.push(p, &mut out);
        }
        r.finish(&mut out);
        out
    }

    fn tone(rate: u32, hz: f64, seconds: f64) -> Vec<f32> {
        (0..(f64::from(rate) * seconds) as usize).map(|i| (i as f64 / f64::from(rate) * hz * std::f64::consts::TAU).sin() as f32 * 0.5).collect()
    }

    #[test]
    fn a_tone_stays_the_same_tone() {
        for rate in [8_000, 11_025, 22_050, 32_000, 44_100, 48_000, 96_000, 192_000] {
            let out = all(rate, &tone(rate, 1_000.0, 0.5), 1_000);
            assert!((7_999..=8_001).contains(&out.len()), "{rate}: {}", out.len());
            let want = tone(RATE as u32, 1_000.0, 0.5);
            // Not at the ends, where the tone begins and stops at once.
            let worst = (500..7_500).map(|i| (out[i] - want[i]).abs()).fold(0.0, f32::max);
            assert!(worst < 0.002, "{rate}: {worst}");
        }
    }

    #[test]
    fn what_is_too_high_goes_away() {
        for hz in [8_600.0, 12_000.0, 15_000.0, 23_000.0] {
            let out = all(48_000, &tone(48_000, hz, 0.5), 480);
            let worst = out[500..7_500].iter().fold(0.0, |a: f32, s| a.max(s.abs()));
            assert!(worst < 0.002, "{hz}: {worst}");
        }
    }

    #[test]
    fn pieces_make_no_difference() {
        let x = tone(44_100, 700.0, 0.2);
        let whole = all(44_100, &x, x.len());
        assert_eq!(whole, all(44_100, &x, 1));
        assert_eq!(whole, all(44_100, &x, 777));
    }

    #[test]
    fn nothing_and_very_little() {
        assert!(all(48_000, &[], 1).is_empty());
        assert_eq!(all(48_000, &[1.0], 1).len(), 1);
        assert_eq!(all(16_000, &[0.1, 0.2], 1), [0.1, 0.2]);
        assert!(all(1_000, &[0.0; 100], 7).len() >= 1_590);
        all(768_000, &[1.0; 1_000], 100);
    }
}

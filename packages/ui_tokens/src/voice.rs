//! Shared Brontes + Lalia voice visual primitives (11 rounded bars, pulsing orb,
//! processing arc, smooth width transitions, reduced-motion static readout).
//!
//! Visual behavior ONLY: no audio capture or listening logic lives here.

use crate::motion::Transition;
use crate::tokens::{Colors, DurationsMs, Rgb};

pub const VOICE_BAR_COUNT: usize = 11;
pub const VOICE_MIN_WIDTH_PX: f32 = 240.0;
pub const VOICE_LIVE_MIN_WIDTH_PX: f32 = 300.0;
pub const VOICE_MAX_WIDTH_PX: f32 = 560.0;
pub const VOICE_HEIGHT_PX: f32 = 40.0;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VoicePhase {
    Hidden,
    Listening { raw: bool },
    Processing { raw: bool },
    Cancelled,
    Error,
}

impl VoicePhase {
    pub const fn accessible_label(self) -> &'static str {
        match self {
            Self::Hidden => "Idle",
            Self::Listening { raw: true } => "Raw dictation",
            Self::Listening { raw: false } => "Listening",
            Self::Processing { .. } => "Transcribing",
            Self::Cancelled => "Cancelled",
            Self::Error => "Dictation error",
        }
    }

    pub const fn accent_color(self) -> Rgb {
        match self {
            Self::Listening { raw: true } | Self::Processing { raw: true } => Colors::MARBLE,
            Self::Listening { raw: false } | Self::Processing { raw: false } | Self::Error => {
                Colors::EMBER
            }
            Self::Hidden | Self::Cancelled => Colors::MUTED,
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct VoiceVisualState {
    pub phase: VoicePhase,
    pub bars: [f32; VOICE_BAR_COUNT],
    pub orb_pulse: f32,
    pub processing_arc_rad: f32,
    width: Transition,
    current_width_target: f32,
}

impl Default for VoiceVisualState {
    fn default() -> Self {
        Self {
            phase: VoicePhase::Hidden,
            bars: [0.18; VOICE_BAR_COUNT],
            orb_pulse: 0.0,
            processing_arc_rad: 0.0,
            width: Transition::new(0.0, DurationsMs::STATE),
            current_width_target: VOICE_MIN_WIDTH_PX,
        }
    }
}

impl VoiceVisualState {
    pub fn set_phase(&mut self, phase: VoicePhase, reduced_motion: bool) {
        self.phase = phase;
        if matches!(phase, VoicePhase::Hidden | VoicePhase::Cancelled) {
            self.bars = [0.18; VOICE_BAR_COUNT];
            self.orb_pulse = 0.0;
            self.set_text_width(0, reduced_motion);
        }
    }

    pub fn set_text_width(&mut self, char_count: usize, reduced_motion: bool) {
        let desired = if char_count == 0 {
            VOICE_MIN_WIDTH_PX
        } else {
            (275.0 + char_count as f32 * 5.2).clamp(VOICE_LIVE_MIN_WIDTH_PX, VOICE_MAX_WIDTH_PX)
        };
        self.current_width_target = desired;
        let normalized = (desired - VOICE_MIN_WIDTH_PX) / (VOICE_MAX_WIDTH_PX - VOICE_MIN_WIDTH_PX);
        self.width.set_target(normalized, reduced_motion);
    }

    pub fn width_px(&self) -> f32 {
        VOICE_MIN_WIDTH_PX + self.width.value() * (VOICE_MAX_WIDTH_PX - VOICE_MIN_WIDTH_PX)
    }

    /// Advances the 11 bars, pulsing orb, processing arc, and capsule width.
    /// Under `reduced_motion`, holds a readable static level/arc with zero continuous oscillation.
    pub fn step(&mut self, level: f32, dt_ms: f32, reduced_motion: bool) {
        self.width.advance(dt_ms, reduced_motion);
        let lvl = level.clamp(0.0, 1.0);
        match self.phase {
            VoicePhase::Listening { .. } => {
                self.step_listening(lvl, dt_ms, reduced_motion);
            }
            VoicePhase::Processing { .. } => {
                self.orb_pulse = if reduced_motion {
                    0.5
                } else {
                    (self.orb_pulse + dt_ms * 0.004) % 1.0
                };
                self.processing_arc_rad = if reduced_motion {
                    std::f32::consts::FRAC_PI_2
                } else {
                    (self.processing_arc_rad + dt_ms * 0.0055) % std::f32::consts::TAU
                };
                self.bars = [0.22; VOICE_BAR_COUNT];
            }
            VoicePhase::Hidden | VoicePhase::Cancelled | VoicePhase::Error => {
                self.orb_pulse = 0.0;
                self.bars = [0.18; VOICE_BAR_COUNT];
            }
        }
    }

    fn step_listening(&mut self, lvl: f32, dt_ms: f32, reduced_motion: bool) {
        if reduced_motion {
            self.orb_pulse = 0.45 + 0.35 * lvl;
            for (i, bar) in self.bars.iter_mut().enumerate() {
                let center_weight = 1.0 - ((i as f32 - 5.0).abs() / 6.0);
                *bar = (0.2 + lvl * 0.7 * center_weight).clamp(0.16, 1.0);
            }
            return;
        }
        let blend = (dt_ms / 80.0).clamp(0.08, 0.65);
        self.orb_pulse += (lvl - self.orb_pulse) * blend;
        for i in (1..VOICE_BAR_COUNT).rev() {
            self.bars[i] += (self.bars[i - 1] - self.bars[i]) * blend;
        }
        let lead = (0.18 + lvl * 0.82).clamp(0.16, 1.0);
        self.bars[0] += (lead - self.bars[0]) * blend;
    }
}

/// Trims a live transcript from the left on word boundaries so the latest words fit on one fixed line.
/// Normalizes embedded newlines and runs of whitespace to single spaces before measuring.
pub fn trim_single_line_tail(text: &str, max_chars: usize) -> String {
    if max_chars == 0 {
        return String::new();
    }
    let words: Vec<&str> = text.split_whitespace().collect();
    if words.is_empty() {
        return String::new();
    }
    let normalized = words.join(" ");
    if normalized.chars().count() <= max_chars {
        return normalized;
    }
    if max_chars <= 2 {
        return "…".chars().take(max_chars).collect();
    }
    let mut kept = Vec::new();
    let mut used = 2; // "… " prefix
    for word in words.iter().rev() {
        let add = word.chars().count() + usize::from(!kept.is_empty());
        if used + add > max_chars && !kept.is_empty() {
            break;
        }
        used += add;
        kept.push(*word);
    }
    kept.reverse();
    let tail = kept.join(" ");
    let prefixed = format!("… {tail}");
    if prefixed.chars().count() <= max_chars {
        prefixed
    } else {
        let take = max_chars.saturating_sub(2);
        let tail_chars: String = tail
            .chars()
            .rev()
            .take(take)
            .collect::<Vec<_>>()
            .into_iter()
            .rev()
            .collect();
        format!("… {tail_chars}")
    }
}

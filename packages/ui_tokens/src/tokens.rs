//! Canonical Marble and Ember (v3.6.0) tokens for native Rust/GTK surfaces.
//!
//! Values match `packages/brand/tokens/design-tokens.v3.json` v3.6.0.
//! Colors are the warm bronze app surfaces; motion is the calm app rhythm.
//! Zero GUI toolkit, windowing, or CLI dependencies.

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Rgb {
    pub r: u8,
    pub g: u8,
    pub b: u8,
}

impl Rgb {
    pub const fn new(r: u8, g: u8, b: u8) -> Self {
        Self { r, g, b }
    }

    pub const fn as_u32(self) -> u32 {
        ((self.r as u32) << 16) | ((self.g as u32) << 8) | (self.b as u32)
    }

    pub fn as_f64_tuple(self) -> (f64, f64, f64) {
        (
            f64::from(self.r) / 255.0,
            f64::from(self.g) / 255.0,
            f64::from(self.b) / 255.0,
        )
    }

    pub fn as_f32_array(self) -> [f32; 3] {
        [
            f32::from(self.r) / 255.0,
            f32::from(self.g) / 255.0,
            f32::from(self.b) / 255.0,
        ]
    }
}

pub const TOKENS_VERSION: &str = "3.6.0";

pub struct Colors;
impl Colors {
    pub const BRAND_BLACK: Rgb = Rgb::new(0x0A, 0x0A, 0x0B);
    pub const GROUND: Rgb = Rgb::new(0x22, 0x22, 0x25);
    pub const SURFACE_1: Rgb = Rgb::new(0x35, 0x2C, 0x29);
    pub const SURFACE_2: Rgb = Rgb::new(0x35, 0x35, 0x38);
    pub const GROUP: Rgb = Rgb::new(0x47, 0x40, 0x3E);
    pub const FIELD: Rgb = Rgb::new(0x47, 0x42, 0x3F);
    pub const SELECTION: Rgb = Rgb::new(0x51, 0x42, 0x3B);
    pub const INK: Rgb = Rgb::new(0xF2, 0xF2, 0xF3);
    pub const BODY: Rgb = Rgb::new(0xDF, 0xDC, 0xDD);
    pub const MUTED: Rgb = Rgb::new(0xBD, 0xB6, 0xB1);
    pub const MARBLE: Rgb = Rgb::new(0xE9, 0xE6, 0xDF);
    pub const ON_MARBLE: Rgb = Rgb::new(0x0A, 0x0A, 0x0B);
    pub const EMBER: Rgb = Rgb::new(0xFF, 0x7A, 0x1A);
    pub const ON_EMBER: Rgb = Rgb::new(0x0A, 0x0A, 0x0B);
    pub const ERROR: Rgb = Rgb::new(0xF2, 0x77, 0x7A);
    pub const DONE: Rgb = Rgb::new(0x5D, 0xB8, 0xA6);
    pub const LINK: Rgb = Rgb::new(0x6A, 0xA8, 0xFF);
    pub const MODEL: Rgb = Rgb::new(0xA7, 0x8B, 0xFA);
    pub const HAIRLINE_ALPHA: f32 = 0.10;
    pub const SCRIM_ALPHA: f32 = 0.64;
    pub const OVERLAY_SURFACE_ALPHA: f64 = 0.96;
}

pub struct Radii;
impl Radii {
    pub const PILL: f32 = 999.0;
    pub const COMPOSER: f32 = 28.0;
    pub const TILE: f32 = 24.0;
    pub const CARD: f32 = 22.0;
    pub const BUBBLE: f32 = 20.0;
    pub const BUBBLE_TAIL: f32 = 6.0;
    pub const COMMAND: f32 = 14.0;
    pub const MEDIA: f32 = 14.0;
    pub const APP_ICON: f32 = 12.0;
    pub const FOCUS: f32 = 6.0;
}

pub struct Spacing;
impl Spacing {
    pub const XS: f32 = 4.0;
    pub const SM: f32 = 8.0;
    pub const MD: f32 = 12.0;
    pub const LG: f32 = 16.0;
    pub const PAGE_INSET: f32 = 18.0;
    pub const XL: f32 = 24.0;
    pub const TOUCH_MIN: f32 = 48.0;
    pub const APPROVAL_CTA_HEIGHT: f32 = 64.0;
    pub const FOCUS_OUTLINE_WIDTH: f32 = 2.0;
    pub const FOCUS_OUTLINE_OFFSET: f32 = 3.0;
}

pub struct DurationsMs;
impl DurationsMs {
    pub const PRESS: f32 = 190.0;
    pub const EXIT: f32 = 140.0;
    pub const STATE: f32 = 360.0;
    pub const PANEL: f32 = 560.0;
    pub const COMPACT: f32 = 220.0;
    pub const MEDIA: f32 = 460.0;
    pub const COPY_FEEDBACK: f32 = 1400.0;
    pub const BUST_FPS: u32 = 8;
    pub const BUST_STEP_MS: f32 = 125.0;
    pub const BUST_BODY_TAU_MS: f32 = 110.0;
}

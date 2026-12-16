//! Shared Lasca mark and adaptive product signature renderer.
//!
//! Policy (branding-visual #38 & pickforge-platform #138):
//! - Interactive install and first interactive launch ONLY.
//! - Wide terminals: Lasca + 5-line ASCII product name without wrapping or clipping.
//! - Narrow terminals: Lasca + plain official product name.
//! - Ultra-narrow terminals: single legible fallback line.
//! - Non-interactive, CI, scripts, JSON, SARIF, hooks, MCP: empty string.

use crate::palette::{Palette, TerminalEnv};

pub const LASCA_WIDTH: usize = 12;
pub const SIGNATURE_GAP: usize = 3;

const LASCA_LINES: [&str; 5] = [
    "   .-==-.   ",
    " .########. ",
    ":#########~:",
    "'######:    ",
    "  '==-'  !  ",
];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Product {
    Talanton,
    Brontes,
    Lalia,
    Lanes,
}

impl Product {
    pub const fn slug(self) -> &'static str {
        match self {
            Self::Talanton => "talanton",
            Self::Brontes => "brontes",
            Self::Lalia => "lalia",
            Self::Lanes => "lanes",
        }
    }

    pub const fn official_name(self) -> &'static str {
        match self {
            Self::Talanton => "Pickforge Talanton",
            Self::Brontes => "Pickforge Brontes",
            Self::Lalia => "Pickforge Lalia",
            Self::Lanes => "Pickforge Lanes",
        }
    }

    pub const fn ascii_name(self) -> [&'static str; 5] {
        match self {
            Self::Talanton => [
                "  ______      __            __          ",
                " /_  __/___ _/ /___ _____  / /_____  ____",
                "  / / / __ `/ / __ `/ __ \\/ __/ __ \\/ __ \\",
                " / / / /_/ / / /_/ / / / / /_/ /_/ / / / /",
                "/_/  \\__,_/_/\\__,_/_/ /_/\\__/\\____/_/ /_/ ",
            ],
            Self::Brontes => [
                "    ____                  __           ",
                "   / __ )_________  ____ / /____  _____",
                "  / __  / ___/ __ \\/ __ \\/ __/ _ \\/ ___/",
                " / /_/ / /  / /_/ / / / / /_/  __(__  ) ",
                "/_____/_/   \\____/_/ /_/\\__/\\___/____/  ",
            ],
            Self::Lalia => [
                "    __          ___      ",
                "   / /   ____ _/ (_)___ _",
                "  / /   / __ `/ / / __ `/",
                " / /___/ /_/ / / / /_/ / ",
                "/_____/\\__,_/_/_/\\__,_/  ",
            ],
            Self::Lanes => [
                "    __                      ",
                "   / /   ____ _____  ___  _____",
                "  / /   / __ `/ __ \\/ _ \\/ ___/",
                " / /___/ /_/ / / / /  __(__  ) ",
                "/_____/\\__,_/_/ /_/\\___/____/  ",
            ],
        }
    }

    pub fn wide_threshold(self, subtitle: Option<&str>) -> usize {
        let art_width = self.ascii_name().iter().map(|l| l.len()).max().unwrap_or(0);
        let meta_width = match subtitle {
            Some(sub) if !sub.is_empty() => "Pickforge  /  ".len() + sub.len(),
            _ => "Pickforge".len(),
        };
        LASCA_WIDTH + SIGNATURE_GAP + art_width.max(meta_width)
    }

    pub fn narrow_threshold(self, subtitle: Option<&str>) -> usize {
        let text_width = self.official_name().len().max(subtitle.map_or(0, str::len));
        LASCA_WIDTH + SIGNATURE_GAP + text_width
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SignatureLayout {
    WideAscii,
    NarrowPlain,
    OneLineFallback,
}

pub fn select_layout(product: Product, subtitle: Option<&str>, columns: usize) -> SignatureLayout {
    if columns >= product.wide_threshold(subtitle) {
        SignatureLayout::WideAscii
    } else if columns >= product.narrow_threshold(subtitle) {
        SignatureLayout::NarrowPlain
    } else {
        SignatureLayout::OneLineFallback
    }
}

pub fn render_signature(
    product: Product,
    subtitle: Option<&str>,
    env: TerminalEnv,
    frame: usize,
) -> String {
    if !env.is_interactive() {
        return String::new();
    }
    let effective_frame = if env.reduced_motion { 0 } else { frame };
    let palette = env.palette();
    match select_layout(product, subtitle, env.columns) {
        SignatureLayout::WideAscii => render_wide(product, subtitle, palette, effective_frame),
        SignatureLayout::NarrowPlain => render_narrow(product, subtitle, palette, effective_frame),
        SignatureLayout::OneLineFallback => {
            render_one_line(product, subtitle, palette, env.columns)
        }
    }
}

fn render_lasca_line(raw: &str, palette: Palette, frame: usize) -> String {
    let chip = if frame % 4 == 1 { '+' } else { '=' };
    let ember_glyph = if frame % 4 == 2 { "@" } else { "*" };
    let with_chip = raw.replace('~', &chip.to_string());
    if let Some((left, right)) = with_chip.split_once('!') {
        format!(
            "{}{}{}",
            palette.marble(left),
            palette.ember(ember_glyph),
            palette.marble(right)
        )
    } else {
        palette.marble(&with_chip)
    }
}

fn render_wide(product: Product, subtitle: Option<&str>, palette: Palette, frame: usize) -> String {
    let art = product.ascii_name();
    let mut lines = Vec::with_capacity(6);
    for (i, lasca) in LASCA_LINES.iter().enumerate() {
        lines.push(format!(
            "{}   {}",
            render_lasca_line(lasca, palette, frame),
            palette.marble(art[i])
        ));
    }
    let meta = match subtitle {
        Some(sub) if !sub.is_empty() => format!("               Pickforge  /  {sub}"),
        _ => "               Pickforge".to_owned(),
    };
    lines.push(palette.muted(&meta));
    lines.join("\n")
}

fn render_narrow(
    product: Product,
    subtitle: Option<&str>,
    palette: Palette,
    frame: usize,
) -> String {
    let sub = subtitle.unwrap_or("");
    let mut lines = Vec::with_capacity(5);
    for (i, lasca) in LASCA_LINES.iter().enumerate() {
        let icon = render_lasca_line(lasca, palette, frame);
        let line = match i {
            1 => format!("{icon}   {}", palette.marble(product.official_name())),
            2 if !sub.is_empty() => format!("{icon}   {}", palette.muted(sub)),
            _ => icon,
        };
        lines.push(line);
    }
    lines.join("\n")
}

fn render_one_line(
    product: Product,
    subtitle: Option<&str>,
    palette: Palette,
    columns: usize,
) -> String {
    let base = match subtitle {
        Some(sub) if !sub.is_empty() => format!("{} · {sub}", product.official_name()),
        _ => product.official_name().to_owned(),
    };
    let full_plain = format!("* {base}");
    if full_plain.len() <= columns {
        format!("{} {}", palette.ember("*"), palette.marble(&base))
    } else {
        let short = product.official_name();
        let clipped: String = short.chars().take(columns.saturating_sub(2)).collect();
        if columns >= 3 {
            format!("{} {}", palette.ember("*"), palette.marble(&clipped))
        } else {
            palette.ember("*")
        }
    }
}

/// Factual install/update stage formatting (no decorative fluff, clear recovery on error).
pub fn format_stage(step: usize, total: usize, message: &str, palette: Palette) -> String {
    format!("{} {message}", palette.muted(&format!("[{step}/{total}]")))
}

pub fn format_installed(destination: &str, next_command: &str, palette: Palette) -> String {
    format!(
        "{}  Installed {destination}\n{}",
        palette.status_label("OK"),
        palette.muted(&format!("$ {next_command}"))
    )
}

pub fn format_failure(step: &str, reason: &str, recovery: &str, palette: Palette) -> String {
    format!(
        "{}  {step}: {reason}\n{}",
        palette.status_label("FAIL"),
        palette.muted(&format!("Recovery: {recovery}"))
    )
}

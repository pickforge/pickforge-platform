//! Marble and Ember (v3.6.0) terminal palette and environment detection.
//!
//! All colors match `tokens/design-tokens.v3.json` v3.6.0:
//! - ember:  #FF7A1A
//! - marble: #E9E6DF
//! - muted:  #BDB6B1 (warm sand)
//! - ink:    #F2F2F3
//! - done:   #5DB8A6
//! - error:  #F3787B

use std::env;
use std::ffi::OsStr;
use std::io::{self, IsTerminal};
use std::process::{Command, Stdio};

pub const EMBER_RGB: (u8, u8, u8) = (255, 122, 26);
pub const MARBLE_RGB: (u8, u8, u8) = (233, 230, 223);
pub const MUTED_RGB: (u8, u8, u8) = (189, 182, 177);
pub const INK_RGB: (u8, u8, u8) = (242, 242, 243);
pub const DONE_RGB: (u8, u8, u8) = (93, 184, 166);
pub const ERROR_RGB: (u8, u8, u8) = (243, 120, 123);

const ANSI_EMBER: &str = "\x1b[1;38;2;255;122;26m";
const ANSI_MARBLE: &str = "\x1b[38;2;233;230;223m";
const ANSI_MUTED: &str = "\x1b[38;2;189;182;177m";
const ANSI_INK: &str = "\x1b[38;2;242;242;243m";
const ANSI_DONE: &str = "\x1b[38;2;93;184;166m";
const ANSI_ERROR: &str = "\x1b[1;38;2;243;120;123m";
const ANSI_RESET: &str = "\x1b[0m";

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum ColorChoice {
    #[default]
    Auto,
    Always,
    Never,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct EnvSnapshot<'a> {
    pub no_color: Option<&'a OsStr>,
    pub term: Option<&'a OsStr>,
    pub reduced_motion: Option<&'a OsStr>,
    pub ci: Option<&'a OsStr>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct TerminalEnv {
    pub is_tty: bool,
    pub columns: usize,
    pub color_enabled: bool,
    pub reduced_motion: bool,
    pub is_ci: bool,
}

impl TerminalEnv {
    pub fn detect_stdout(choice: ColorChoice) -> Self {
        let is_tty = io::stdout().is_terminal();
        Self::detect_for_stream(choice, is_tty, OutputStream::Stdout)
    }

    pub fn detect_stderr(choice: ColorChoice) -> Self {
        let is_tty = io::stderr().is_terminal();
        Self::detect_for_stream(choice, is_tty, OutputStream::Stderr)
    }

    fn detect_for_stream(choice: ColorChoice, is_tty: bool, stream: OutputStream) -> Self {
        let no_color = env::var_os("NO_COLOR");
        let term = env::var_os("TERM");
        let reduced_motion = env::var_os("REDUCED_MOTION");
        let ci = env::var_os("CI");
        Self::from_parts(
            choice,
            is_tty,
            detect_columns(is_tty, stream),
            EnvSnapshot {
                no_color: no_color.as_deref(),
                term: term.as_deref(),
                reduced_motion: reduced_motion.as_deref(),
                ci: ci.as_deref(),
            },
        )
    }

    pub fn from_parts(
        choice: ColorChoice,
        is_tty: bool,
        columns: usize,
        vars: EnvSnapshot<'_>,
    ) -> Self {
        let dumb = vars.term == Some(OsStr::new("dumb"));
        // Per no-color.org, any non-empty NO_COLOR value (including "0" or "false") disables color.
        let no_color_set = vars.no_color.is_some_and(|v| !v.is_empty());
        let color_enabled = match choice {
            ColorChoice::Always => true,
            ColorChoice::Never => false,
            ColorChoice::Auto => is_tty && !no_color_set && !dumb,
        };
        Self {
            is_tty,
            columns: columns.max(1),
            color_enabled,
            reduced_motion: is_truthy(vars.reduced_motion) || dumb,
            is_ci: is_truthy(vars.ci),
        }
    }

    pub fn is_interactive(&self) -> bool {
        self.is_tty && !self.is_ci
    }

    pub fn palette(&self) -> Palette {
        Palette {
            enabled: self.color_enabled,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Palette {
    enabled: bool,
}

impl Palette {
    pub const PLAIN: Self = Self { enabled: false };
    pub const COLOR: Self = Self { enabled: true };

    pub fn is_enabled(self) -> bool {
        self.enabled
    }

    pub fn ember(self, text: &str) -> String {
        self.paint(ANSI_EMBER, text)
    }

    pub fn marble(self, text: &str) -> String {
        self.paint(ANSI_MARBLE, text)
    }

    pub fn muted(self, text: &str) -> String {
        self.paint(ANSI_MUTED, text)
    }

    pub fn ink(self, text: &str) -> String {
        self.paint(ANSI_INK, text)
    }

    pub fn done(self, text: &str) -> String {
        self.paint(ANSI_DONE, text)
    }

    pub fn error(self, text: &str) -> String {
        self.paint(ANSI_ERROR, text)
    }

    pub fn status_label(self, label: &str) -> String {
        match label {
            "FAIL" | "ERROR" => self.error(label),
            "PASS" | "OK" => self.done(label),
            "WARN" | "UNVERIFIED" | "SKIP" => self.muted(label),
            _ => label.to_owned(),
        }
    }

    fn paint(self, code: &str, text: &str) -> String {
        if self.enabled && !text.is_empty() {
            format!("{code}{text}{ANSI_RESET}")
        } else {
            text.to_owned()
        }
    }
}

fn is_truthy(value: Option<&OsStr>) -> bool {
    value.is_some_and(|v| !v.is_empty() && v != OsStr::new("0") && v != OsStr::new("false"))
}

#[derive(Clone, Copy)]
enum OutputStream {
    Stdout,
    Stderr,
}

fn detect_columns(is_tty: bool, stream: OutputStream) -> usize {
    if let Some(cols) = env::var("COLUMNS")
        .ok()
        .and_then(|s| s.parse::<usize>().ok())
        .filter(|&c| c > 0)
    {
        return cols;
    }
    if is_tty && let Some(cols) = query_stream_columns(stream) {
        return cols;
    }
    80
}

#[cfg(unix)]
fn query_stream_columns(stream: OutputStream) -> Option<usize> {
    use std::os::fd::AsFd;
    // Duplicate the target output fd onto stty's stdin so piped/redirected process stdin
    // never breaks terminal width detection for stdout/stderr.
    let owned = match stream {
        OutputStream::Stdout => io::stdout().as_fd().try_clone_to_owned().ok()?,
        OutputStream::Stderr => io::stderr().as_fd().try_clone_to_owned().ok()?,
    };
    let output = Command::new("stty")
        .arg("size")
        .stdin(Stdio::from(owned))
        .stderr(Stdio::null())
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    String::from_utf8_lossy(&output.stdout)
        .split_whitespace()
        .nth(1)?
        .parse::<usize>()
        .ok()
        .filter(|&c| c > 0)
}

#[cfg(not(unix))]
fn query_stream_columns(_stream: OutputStream) -> Option<usize> {
    None
}

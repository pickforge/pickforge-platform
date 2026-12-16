//! Per-product first interactive launch state stored in the user's app state directory.
//!
//! Never writes into the working directory. Requires an absolute state root, uses atomic
//! `create_new(true)` creation so concurrent first launches never duplicate the signature,
//! and continues compactly if state is unavailable.

use std::env;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::{Path, PathBuf};

use crate::palette::TerminalEnv;
use crate::signature::Product;

const MARKER_FILE: &str = "first-launch-seen";

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum InvocationKind {
    InteractiveCommand,
    HelpOrVersion,
    ProbeOrAlias,
    StructuredOutput,
    Automation,
}

pub fn should_show_first_launch(
    product: Product,
    invocation: InvocationKind,
    env: TerminalEnv,
    state_dir_override: Option<&Path>,
) -> bool {
    if invocation != InvocationKind::InteractiveCommand || !env.is_interactive() {
        return false;
    }
    let Some(dir) = state_dir_override
        .filter(|p| p.is_absolute())
        .map(PathBuf::from)
        .or_else(|| default_state_dir(product))
    else {
        return false;
    };
    if fs::create_dir_all(&dir).is_err() {
        return false;
    }
    let marker = dir.join(MARKER_FILE);
    match OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&marker)
    {
        Ok(mut file) => {
            let _ = writeln!(file, "v1 {}", product.slug());
            true
        }
        Err(_) => false,
    }
}

pub fn default_state_dir(product: Product) -> Option<PathBuf> {
    default_state_dir_from(
        product,
        env::var_os("XDG_STATE_HOME").as_deref(),
        env::var_os("HOME")
            .or_else(|| env::var_os("USERPROFILE"))
            .as_deref(),
    )
}

pub(crate) fn default_state_dir_from(
    product: Product,
    xdg_state_home: Option<&std::ffi::OsStr>,
    home: Option<&std::ffi::OsStr>,
) -> Option<PathBuf> {
    if let Some(xdg) = xdg_state_home
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
    {
        return Some(xdg.join("pickforge").join(product.slug()));
    }
    let abs_home = home
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())?;
    Some(abs_home.join(".pickforge").join(product.slug()))
}

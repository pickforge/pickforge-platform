pub mod first_use;
pub mod installer;
pub mod palette;
pub mod signature;

pub use first_use::{InvocationKind, default_state_dir, should_show_first_launch};
pub use installer::{generate_posix_sh_snippet, generate_powershell_snippet};
pub use palette::{
    ColorChoice, DONE_RGB, EMBER_RGB, ERROR_RGB, EnvSnapshot, INK_RGB, MARBLE_RGB, MUTED_RGB,
    Palette, TerminalEnv,
};
pub use signature::{
    LASCA_WIDTH, Product, SIGNATURE_GAP, SignatureLayout, format_failure, format_installed,
    format_stage, render_signature, select_layout,
};

#[cfg(test)]
mod tests {
    use super::*;
    use std::env;
    use std::ffi::OsStr;
    use std::fs;
    use std::process::Command;

    fn strip_ansi(s: &str) -> String {
        let mut out = String::with_capacity(s.len());
        let mut chars = s.chars().peekable();
        while let Some(c) = chars.next() {
            if c == '\x1b' && chars.peek() == Some(&'[') {
                chars.next();
                for ch in chars.by_ref() {
                    if ch == 'm' {
                        break;
                    }
                }
            } else {
                out.push(c);
            }
        }
        out
    }

    #[test]
    fn palette_matches_pinned_v3_3_tokens_json() {
        let json = include_str!("../../brand/tokens/design-tokens.v3.json");
        assert!(json.contains("\"version\": \"3.6.0\""));
        assert!(json.contains("#FF7A1A"));
        assert!(json.contains("#E9E6DF"));
        assert!(json.contains("#BDB6B1"));
        assert!(json.contains("#F2F2F3"));
        assert_eq!(EMBER_RGB, (255, 122, 26));
        assert_eq!(MARBLE_RGB, (233, 230, 223));
        assert_eq!(MUTED_RGB, (189, 182, 177));
        assert_eq!(INK_RGB, (242, 242, 243));
        assert!(json.contains("#5DB8A6"));
        assert!(json.contains("#F3787B"));
        assert_eq!(DONE_RGB, (93, 184, 166));
        assert_eq!(ERROR_RGB, (243, 120, 123));
    }

    #[test]
    fn signature_adapts_across_40_80_and_120_columns_without_wrapping() {
        for product in [
            Product::Talanton,
            Product::Brontes,
            Product::Lalia,
            Product::Lanes,
        ] {
            for cols in [24, 40, 80, 120] {
                let env = TerminalEnv::from_parts(
                    ColorChoice::Auto,
                    true,
                    cols,
                    EnvSnapshot {
                        term: Some(OsStr::new("xterm-256color")),
                        ..Default::default()
                    },
                );
                let out = render_signature(product, Some("Linux / x86_64"), env, 0);
                assert!(!out.is_empty());
                let plain = strip_ansi(&out);
                for line in plain.lines() {
                    assert!(
                        line.chars().count() <= cols,
                        "Line wrapped for {product:?} at {cols} cols: {line:?} (len {})",
                        line.chars().count()
                    );
                }
            }
        }
        // Check exact threshold transitions for Talanton
        let t = Product::Talanton;
        let threshold = t.wide_threshold(Some("Linux / x86_64"));
        assert_eq!(
            select_layout(t, Some("Linux / x86_64"), threshold),
            SignatureLayout::WideAscii
        );
        assert_eq!(
            select_layout(t, Some("Linux / x86_64"), threshold - 1),
            SignatureLayout::NarrowPlain
        );
        assert_eq!(
            select_layout(t, Some("Linux / x86_64"), 24),
            SignatureLayout::OneLineFallback
        );
    }

    #[test]
    fn non_tty_ci_no_color_and_reduced_motion_rules() {
        let non_tty = TerminalEnv::from_parts(ColorChoice::Auto, false, 80, EnvSnapshot::default());
        assert_eq!(render_signature(Product::Talanton, None, non_tty, 0), "");

        let ci = TerminalEnv::from_parts(
            ColorChoice::Auto,
            true,
            80,
            EnvSnapshot {
                ci: Some(OsStr::new("true")),
                ..Default::default()
            },
        );
        assert_eq!(render_signature(Product::Talanton, None, ci, 0), "");

        let no_color = TerminalEnv::from_parts(
            ColorChoice::Auto,
            true,
            80,
            EnvSnapshot {
                no_color: Some(OsStr::new("1")),
                term: Some(OsStr::new("xterm")),
                ..Default::default()
            },
        );
        let plain = render_signature(Product::Talanton, Some("Linux / x86_64"), no_color, 0);
        assert!(!plain.contains('\x1b'));
        assert!(plain.contains("Pickforge"));

        let reduced = TerminalEnv::from_parts(
            ColorChoice::Never,
            true,
            80,
            EnvSnapshot {
                term: Some(OsStr::new("xterm")),
                reduced_motion: Some(OsStr::new("1")),
                ..Default::default()
            },
        );
        assert_eq!(
            render_signature(Product::Talanton, None, reduced, 0),
            render_signature(Product::Talanton, None, reduced, 2)
        );
    }

    #[test]
    fn first_launch_shows_once_and_skips_help_probes_and_structured_output() {
        let tmp = env::temp_dir().join(format!("pf-cli-ui-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&tmp);
        let tty = TerminalEnv::from_parts(ColorChoice::Auto, true, 80, EnvSnapshot::default());

        assert!(!should_show_first_launch(
            Product::Talanton,
            InvocationKind::HelpOrVersion,
            tty,
            Some(&tmp)
        ));
        assert!(!should_show_first_launch(
            Product::Talanton,
            InvocationKind::ProbeOrAlias,
            tty,
            Some(&tmp)
        ));
        assert!(!should_show_first_launch(
            Product::Talanton,
            InvocationKind::StructuredOutput,
            tty,
            Some(&tmp)
        ));
        assert!(should_show_first_launch(
            Product::Talanton,
            InvocationKind::InteractiveCommand,
            tty,
            Some(&tmp)
        ));
        assert!(!should_show_first_launch(
            Product::Talanton,
            InvocationKind::InteractiveCommand,
            tty,
            Some(&tmp)
        ));
        let _ = fs::remove_dir_all(&tmp);
    }

    #[test]
    fn no_color_zero_and_false_still_disable_auto_color() {
        for raw in ["0", "false", "1"] {
            let env = TerminalEnv::from_parts(
                ColorChoice::Auto,
                true,
                80,
                EnvSnapshot {
                    no_color: Some(OsStr::new(raw)),
                    term: Some(OsStr::new("xterm")),
                    ..Default::default()
                },
            );
            assert!(!env.color_enabled, "NO_COLOR={raw} must disable color");
        }
    }

    #[test]
    fn relative_xdg_state_home_falls_back_to_home() {
        let dir = first_use::default_state_dir_from(
            Product::Talanton,
            Some(OsStr::new("relative/state")),
            Some(OsStr::new("/home/tester")),
        );
        assert_eq!(
            dir,
            Some(std::path::PathBuf::from("/home/tester/.pickforge/talanton"))
        );
    }

    #[test]
    fn posix_sh_and_powershell_snippets_are_valid_and_match_thresholds() {
        for product in [Product::Talanton, Product::Brontes, Product::Lalia] {
            let sh = generate_posix_sh_snippet(product);
            let ps = generate_powershell_snippet(product);
            // PowerShell ASCII art must live inside single-quoted literals so backticks stay literal.
            assert!(ps.contains("$a = @("));
            assert!(!ps.contains("Write-Host \"${m}"));
            // Syntax-check and execute generated POSIX shell snippet at 10 and 40 cols with long target.
            let tmp_sh = env::temp_dir().join(format!("pf-sig-{}.sh", product.slug()));
            fs::write(&tmp_sh, &sh).unwrap();
            let status = Command::new("sh").arg("-n").arg(&tmp_sh).status().unwrap();
            assert!(status.success(), "sh -n failed for {}", product.slug());

            for cols in [10usize, 40, 80] {
                let script = format!(
                    ". '{}'\npf_sig_colors\n_t='Linux / aarch64-unknown-linux-musl'\n_tlen=${{#_t}}\n_meta_w=$((14 + _tlen))\n_wide_min=$((15 + ({} > _meta_w ? {} : _meta_w)))\n_narrow_min=$((15 + ({} > _tlen ? {} : _tlen)))\nif [ {cols} -ge $_wide_min ]; then pf_sig_wide \"$_t\"; elif [ {cols} -ge $_narrow_min ]; then pf_sig_narrow \"$_t\"; else pf_sig_one_line \"$_t\" {cols}; fi",
                    tmp_sh.display(),
                    product
                        .ascii_name()
                        .iter()
                        .map(|l| l.len())
                        .max()
                        .unwrap_or(0),
                    product
                        .ascii_name()
                        .iter()
                        .map(|l| l.len())
                        .max()
                        .unwrap_or(0),
                    product.official_name().len(),
                    product.official_name().len(),
                );
                let out = Command::new("sh")
                    .env("NO_COLOR", "1")
                    .arg("-c")
                    .arg(script)
                    .output()
                    .unwrap();
                assert!(out.status.success());
                let text = String::from_utf8_lossy(&out.stdout);
                for line in text.lines() {
                    assert!(
                        line.chars().count() <= cols,
                        "POSIX snippet wrapped for {product:?} at {cols} cols: {line:?} (len {})",
                        line.chars().count()
                    );
                }
            }
            let _ = fs::remove_file(&tmp_sh);
        }
    }

    #[test]
    fn factual_stage_installed_and_failure_formatters_preserve_meaning_without_color() {
        let stage = format_stage(2, 4, "Downloading archive...", Palette::PLAIN);
        assert_eq!(stage, "[2/4] Downloading archive...");
        let ok = format_installed("~/.local/bin/talanton", "talanton setup", Palette::PLAIN);
        assert!(ok.contains("OK  Installed ~/.local/bin/talanton"));
        assert!(ok.contains("$ talanton setup"));
        let err = format_failure(
            "Checking SHA-256",
            "checksum mismatch",
            "rerun installer",
            Palette::PLAIN,
        );
        assert!(err.contains("FAIL  Checking SHA-256: checksum mismatch"));
        assert!(err.contains("Recovery: rerun installer"));
    }
}

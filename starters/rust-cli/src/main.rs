use std::io::{self, Write};
use std::process::ExitCode;

use pickforge_cli_ui::{
    ColorChoice, InvocationKind, Palette, Product, TerminalEnv, format_failure, format_stage,
    render_signature, should_show_first_launch,
};

const NAME: &str = "{{PRODUCT_NAME}}";
const SLUG: &str = "{{PRODUCT_SLUG}}";
/// `pickforge-cli-ui` only knows shipped products. Add a variant for this
/// product there, bump the pinned `rev`, and switch this constant.
const SIGNATURE: Product = Product::Talanton;
const STAGES: [&str; 3] = ["Checking workspace", "Fetching data", "Writing results"];
const FAIL_AT: usize = 2;
const FAIL_REASON: &str = "connection refused";

#[derive(Debug, PartialEq, Eq)]
enum Command {
    Help,
    Version,
    Run { json: bool, fail: bool },
}

fn parse(args: &[String]) -> Result<Command, String> {
    let mut iter = args.iter().map(String::as_str);
    match iter.next() {
        None | Some("-h" | "--help" | "help") => Ok(Command::Help),
        Some("-V" | "--version") => Ok(Command::Version),
        Some("run") => {
            let (mut json, mut fail) = (false, false);
            for flag in iter {
                match flag {
                    "--json" => json = true,
                    "--fail" => fail = true,
                    other => return Err(format!("unknown flag {other}")),
                }
            }
            Ok(Command::Run { json, fail })
        }
        Some(other) => Err(format!("unknown command {other}")),
    }
}

fn help() -> String {
    format!(
        "{NAME}\n\nUsage: {SLUG} run [--json] [--fail]\n\n  --json     Print one JSON object and no decoration\n  --fail     Simulate a recoverable failure\n  -h, --help\n  -V, --version\n"
    )
}

/// Runs the action. Returns the exit code.
fn run(json: bool, fail: bool, palette: Palette, out: &mut impl Write) -> io::Result<u8> {
    let total = STAGES.len();
    let failed_stage = fail.then(|| STAGES[FAIL_AT - 1]);
    if json {
        match failed_stage {
            Some(stage) => writeln!(
                out,
                r#"{{"product":"{SLUG}","status":"error","stage":"{stage}","reason":"{FAIL_REASON}","recovery":"{SLUG} run"}}"#
            )?,
            None => writeln!(
                out,
                r#"{{"product":"{SLUG}","status":"ok","stages":{total}}}"#
            )?,
        }
        return Ok(u8::from(fail));
    }
    for (index, stage) in STAGES.iter().enumerate() {
        writeln!(out, "{}", format_stage(index + 1, total, stage, palette))?;
        if Some(*stage) == failed_stage {
            let recovery = format!("check the connection, then run `{SLUG} run`");
            writeln!(
                out,
                "{}",
                format_failure(stage, FAIL_REASON, &recovery, palette)
            )?;
            return Ok(1);
        }
    }
    writeln!(out, "{}  Done", palette.status_label("OK"))?;
    Ok(0)
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let env = TerminalEnv::detect_stdout(ColorChoice::Auto);
    let mut out = io::stdout().lock();
    let code = match parse(&args) {
        Ok(Command::Help) => write!(out, "{}", help()).map(|()| 0),
        Ok(Command::Version) => writeln!(out, "{SLUG} {}", env!("CARGO_PKG_VERSION")).map(|()| 0),
        Ok(Command::Run { json, fail }) => {
            let kind = if json {
                InvocationKind::StructuredOutput
            } else {
                InvocationKind::InteractiveCommand
            };
            if should_show_first_launch(SIGNATURE, kind, env, None) {
                let _ = writeln!(out, "{}", render_signature(SIGNATURE, Some(NAME), env, 0));
            }
            run(json, fail, env.palette(), &mut out)
        }
        Err(message) => {
            eprintln!("{SLUG}: {message}\nRun `{SLUG} --help` for usage.");
            Ok(2)
        }
    };
    ExitCode::from(code.unwrap_or(1))
}

#[cfg(test)]
mod tests {
    use super::*;
    use pickforge_cli_ui::EnvSnapshot;
    use std::ffi::OsStr;

    fn output(json: bool, fail: bool, palette: Palette) -> (u8, String) {
        let mut buf = Vec::new();
        let code = run(json, fail, palette, &mut buf).unwrap();
        (code, String::from_utf8(buf).unwrap())
    }

    #[test]
    fn parses_commands_and_rejects_unknown_flags() {
        assert_eq!(parse(&[]), Ok(Command::Help));
        let args = ["run".to_string(), "--json".to_string()];
        assert_eq!(
            parse(&args),
            Ok(Command::Run {
                json: true,
                fail: false
            })
        );
        assert!(parse(&["run".to_string(), "--nope".to_string()]).is_err());
    }

    #[test]
    fn json_output_is_one_undecorated_line() {
        for (fail, code) in [(false, 0), (true, 1)] {
            let (got, text) = output(true, fail, Palette::COLOR);
            assert_eq!(got, code);
            assert_eq!(text.lines().count(), 1);
            assert!(!text.contains('\x1b'));
            assert!(text.starts_with('{') && text.trim_end().ends_with('}'));
        }
    }

    #[test]
    fn no_color_and_dumb_terminals_print_plain_stages_and_recovery() {
        for snapshot in [
            EnvSnapshot {
                no_color: Some(OsStr::new("1")),
                ..Default::default()
            },
            EnvSnapshot {
                term: Some(OsStr::new("dumb")),
                ..Default::default()
            },
        ] {
            let env = TerminalEnv::from_parts(ColorChoice::Auto, true, 80, snapshot);
            let (code, text) = output(false, true, env.palette());
            assert_eq!(code, 1);
            assert!(!text.contains('\x1b'));
            assert!(text.contains("[2/3] Fetching data"));
            assert!(text.contains(&format!(
                "Recovery: check the connection, then run `{SLUG} run`"
            )));
        }
    }
}

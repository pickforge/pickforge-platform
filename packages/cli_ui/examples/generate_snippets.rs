use std::env;
use std::fs;
use std::path::PathBuf;
use std::process;

use pickforge_cli_ui::{Product, generate_posix_sh_snippet, generate_powershell_snippet};

fn main() {
    let mode = env::args().nth(1).unwrap_or_else(|| "--check".to_owned());
    let dir = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("snippets");
    let products = [Product::Talanton, Product::Brontes, Product::Lalia];

    if mode == "--write" {
        fs::create_dir_all(&dir).expect("create snippets dir");
    }

    let mut drifted = false;
    for product in products {
        let slug = product.slug();
        let pairs = [
            (
                dir.join(format!("{slug}-signature.sh")),
                generate_posix_sh_snippet(product),
            ),
            (
                dir.join(format!("{slug}-signature.ps1")),
                generate_powershell_snippet(product),
            ),
        ];
        for (path, expected) in pairs {
            if mode == "--write" {
                fs::write(&path, expected).expect("write snippet");
                println!("Wrote {}", path.display());
            } else {
                let actual = fs::read_to_string(&path).unwrap_or_default();
                if actual != expected {
                    eprintln!("DRIFT: {}", path.display());
                    drifted = true;
                }
            }
        }
    }

    if drifted {
        process::exit(1);
    }
    if mode != "--write" {
        println!("Verified generated POSIX sh and PowerShell installer snippets.");
    }
}

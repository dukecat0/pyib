//! Thin `pyib-safe` wrapper that forwards to the sibling `pyib` binary with
//! `--safe` enabled.

use std::env;
use std::path::PathBuf;
use std::process::{self, Command};

fn pyib_path() -> PathBuf {
    let exe_name = if cfg!(windows) { "pyib.exe" } else { "pyib" };
    if let Ok(current) = env::current_exe() {
        if let Some(dir) = current.parent() {
            let sibling = dir.join(exe_name);
            if sibling.exists() {
                return sibling;
            }
        }
    }
    PathBuf::from(exe_name)
}

fn main() {
    let mut cmd = Command::new(pyib_path());
    let rest: Vec<_> = env::args_os().skip(1).collect();
    if matches!(rest.first().and_then(|a| a.to_str()), Some("--help" | "-h")) {
        cmd.arg("--help");
    } else {
        cmd.arg("--safe");
        cmd.args(rest);
    }

    #[cfg(unix)]
    {
        use std::os::unix::process::CommandExt;
        let err = cmd.exec();
        eprintln!("error: failed to exec pyib: {err}");
        process::exit(1);
    }

    #[cfg(not(unix))]
    {
        match cmd.status() {
            Ok(status) => process::exit(status.code().unwrap_or(1)),
            Err(err) => {
                eprintln!("error: failed to run pyib: {err}");
                process::exit(1);
            }
        }
    }
}

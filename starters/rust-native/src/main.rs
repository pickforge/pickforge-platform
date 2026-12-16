//! Headless state flow for one primary action. Render `Action` with the window or
//! overlay crate the product picks; colors and motion stay in `pickforge-ui-tokens`.

use pickforge_ui_tokens::{Colors, DurationsMs, Rgb, Transition};

const NAME: &str = "{{PRODUCT_NAME}}";

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Phase {
    Idle,
    Loading,
    Failed,
    Done,
}

/// One action whose status line fades in with `ease-forge` on every phase change.
pub struct Action {
    phase: Phase,
    reveal: Transition,
    reduced_motion: bool,
}

impl Action {
    pub fn new(reduced_motion: bool) -> Self {
        Self {
            phase: Phase::Idle,
            reveal: Transition::new(1.0, DurationsMs::STATE),
            reduced_motion,
        }
    }

    pub fn phase(&self) -> Phase {
        self.phase
    }

    /// Starts from Idle and retries from Failed. Ignored otherwise.
    pub fn start(&mut self) {
        if matches!(self.phase, Phase::Idle | Phase::Failed) {
            self.enter(Phase::Loading);
        }
    }

    pub fn finish(&mut self, ok: bool) {
        if self.phase == Phase::Loading {
            self.enter(if ok { Phase::Done } else { Phase::Failed });
        }
    }

    pub fn advance(&mut self, dt_ms: f32) -> bool {
        self.reveal.advance(dt_ms, self.reduced_motion)
    }

    /// Status line opacity in `[0, 1]`.
    pub fn reveal(&self) -> f32 {
        self.reveal.value()
    }

    pub fn accent(&self) -> Rgb {
        match self.phase {
            Phase::Idle => Colors::MUTED,
            Phase::Loading | Phase::Done => Colors::MARBLE,
            Phase::Failed => Colors::EMBER,
        }
    }

    pub fn status(&self) -> &'static str {
        match self.phase {
            Phase::Idle => "Not synced",
            Phase::Loading => "Syncing",
            Phase::Failed => "No connection. Retry.",
            Phase::Done => "Up to date",
        }
    }

    fn enter(&mut self, phase: Phase) {
        self.phase = phase;
        self.reveal = Transition::new(0.0, DurationsMs::STATE);
        self.reveal.set_target(1.0, self.reduced_motion);
    }
}

fn main() {
    let reduced_motion =
        std::env::var_os("REDUCED_MOTION").is_some_and(|v| !v.is_empty() && v != "0");
    let mut action = Action::new(reduced_motion);
    println!("{NAME}");
    // The first attempt fails so the retry path is visible.
    for ok in [false, true] {
        action.start();
        play(&mut action);
        action.finish(ok);
        play(&mut action);
    }
}

/// Prints the status line at 60 fps frames until the fade settles.
fn play(action: &mut Action) {
    loop {
        let Rgb { r, g, b } = action.accent();
        println!(
            "#{r:02X}{g:02X}{b:02X}  {:<22} opacity {:.2}",
            action.status(),
            action.reveal()
        );
        if !action.advance(1000.0 / 60.0) {
            break;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use pickforge_ui_tokens::ease_forge;

    #[test]
    fn loading_failure_retry_success() {
        let mut action = Action::new(false);
        action.finish(true);
        assert_eq!(action.phase(), Phase::Idle);
        action.start();
        assert_eq!(action.phase(), Phase::Loading);
        action.finish(false);
        assert_eq!(
            (action.phase(), action.accent()),
            (Phase::Failed, Colors::EMBER)
        );
        action.start();
        action.finish(true);
        assert_eq!(action.phase(), Phase::Done);
        action.start();
        assert_eq!(action.phase(), Phase::Done);
    }

    #[test]
    fn status_eases_in_and_reduced_motion_is_instant() {
        let mut action = Action::new(false);
        action.start();
        assert_eq!(action.reveal(), 0.0);
        action.advance(DurationsMs::STATE / 2.0);
        assert!((action.reveal() - ease_forge(0.5)).abs() < 1e-4);
        action.advance(DurationsMs::STATE);
        assert_eq!(action.reveal(), 1.0);

        let mut reduced = Action::new(true);
        reduced.start();
        assert_eq!(reduced.reveal(), 1.0);
        assert!(!reduced.advance(16.0));
    }
}

use crate::{
    samples::{confirm, line},
    ui::*,
};
use gtk::{glib, prelude::*};
use std::{cell::Cell, rc::Rc, time::Duration};

#[derive(Clone, Copy, PartialEq, Debug)]
enum Phase {
    Ready,
    Loading,
    Paused,
    Failed,
    Done,
}

impl Phase {
    fn action(self, full: bool) -> &'static str {
        match self {
            Self::Ready if full => "Download",
            Self::Ready => "Start",
            Self::Loading if full => "Pause",
            Self::Loading => "Cancel",
            Self::Paused => "Resume",
            Self::Failed => "Retry",
            Self::Done if full => "Selected",
            Self::Done => "Done",
        }
    }
}

struct Demo {
    scenario: &'static str,
    phase: Cell<Phase>,
    step: Cell<u8>,
    status: gtk::Label,
    progress: gtk::ProgressBar,
    error: gtk::Label,
    action: glib::WeakRef<gtk::Button>,
    timer: Cell<Option<glib::SourceId>>,
}

impl Drop for Demo {
    fn drop(&mut self) {
        if let Some(timer) = self.timer.take() {
            timer.remove();
        }
    }
}

fn tick(scenario: &str, step: u8) -> Phase {
    match (scenario, step) {
        ("all" | "block", 10) => Phase::Paused,
        ("all" | "fail", 16) => Phase::Failed,
        (_, 20..) => Phase::Done,
        _ => Phase::Loading,
    }
}

impl Demo {
    fn setup(&self) -> bool {
        matches!(self.scenario, "setup" | "all")
    }

    fn show(&self, phase: Phase) {
        let Some(action) = self.action.upgrade() else {
            return;
        };
        self.phase.set(phase);
        let percent = self.step.get() * 5;
        let status = match phase {
            Phase::Ready if self.setup() => "No models installed".to_owned(),
            Phase::Ready => "Ready".to_owned(),
            Phase::Loading => format!("Downloading {percent}%"),
            Phase::Paused | Phase::Failed => format!("Paused at {percent}%"),
            Phase::Done => "Installed".to_owned(),
        };
        self.status.set_text(&status);
        self.error.set_visible(phase == Phase::Failed);
        self.progress
            .set_visible(!matches!(phase, Phase::Done | Phase::Ready));
        self.progress.set_fraction(f64::from(percent) / 100.);
        action.set_sensitive(phase != Phase::Done);
        action.set_label(phase.action(self.scenario == "all"));
        if phase == Phase::Loading {
            action.add_css_class("running")
        } else {
            action.remove_css_class("running")
        }
    }

    fn reset(&self) {
        self.step.set(0);
        self.show(Phase::Ready);
    }

    fn ask(self: &Rc<Self>, setup: bool) {
        let Some(action) = self.action.upgrade() else {
            return;
        };
        let (question, accept) = if setup {
            ("Download Lalia Small?", "Download")
        } else {
            ("Wi-Fi disconnected. Continue on mobile data?", "Continue")
        };
        confirm(
            &action,
            question,
            accept,
            glib::clone!(
                #[weak(rename_to=demo)]
                self,
                move |yes| {
                    if yes {
                        demo.start();
                    } else if !setup && demo.scenario == "all" {
                        demo.step.set(9);
                        demo.show(Phase::Paused);
                    } else {
                        demo.reset();
                    }
                }
            ),
        );
    }

    fn act(self: &Rc<Self>) {
        match self.phase.get() {
            Phase::Ready if self.setup() => self.ask(true),
            Phase::Loading => {
                if let Some(timer) = self.timer.take() {
                    timer.remove();
                }
                if self.scenario == "all" {
                    self.show(Phase::Paused)
                } else {
                    self.reset()
                }
                if let Some(b) = self.action.upgrade() {
                    b.grab_focus();
                }
            }
            Phase::Done => (),
            _ => self.start(),
        }
    }

    fn start(self: &Rc<Self>) {
        self.show(Phase::Loading);
        let weak = Rc::downgrade(self);
        self.timer.set(Some(glib::timeout_add_local(
            Duration::from_millis(250),
            move || {
                let Some(demo) = weak.upgrade() else {
                    return glib::ControlFlow::Break;
                };
                let step = demo.step.get() + 1;
                demo.step.set(step);
                let phase = tick(demo.scenario, step);
                demo.show(phase);
                if phase == Phase::Loading {
                    return glib::ControlFlow::Continue;
                }
                demo.timer.take();
                if phase == Phase::Paused {
                    demo.ask(false);
                }
                glib::ControlFlow::Break
            },
        )));
    }
}

pub fn demo(scenario: &'static str) -> (gtk::Box, gtk::Button) {
    let panel = column();
    let action = button("Start", "primary");
    let demo = Rc::new(Demo {
        scenario,
        phase: Phase::Ready.into(),
        step: 0.into(),
        status: label("", "muted"),
        progress: gtk::ProgressBar::new(),
        error: label("Connection lost", "error"),
        action: action.downgrade(),
        timer: Cell::new(None),
    });
    panel.append(&demo.status);
    panel.append(&line("Lalia Small", &action));
    panel.append(&demo.progress);
    panel.append(&demo.error);
    let locked = button(
        if scenario == "all" {
            "Unavailable"
        } else {
            "Locked"
        },
        "secondary",
    );
    locked.set_sensitive(false);
    panel.append(&line("Lalia Large", &locked));
    demo.reset();
    action.connect_clicked(move |_| demo.act());
    (panel, action)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn recovery_does_not_repeat_a_previous_prompt() {
        for scenario in ["normal", "setup", "block", "fail", "all"] {
            let stops: Vec<_> = (1..=20)
                .filter_map(|step| {
                    let phase = tick(scenario, step);
                    (phase != Phase::Loading).then_some((step, phase))
                })
                .collect();
            let mut expected = vec![];
            if matches!(scenario, "all" | "block") {
                expected.push((10, Phase::Paused));
            }
            if matches!(scenario, "all" | "fail") {
                expected.push((16, Phase::Failed));
            }
            expected.push((20, Phase::Done));
            assert_eq!(stops, expected);
        }
    }
}

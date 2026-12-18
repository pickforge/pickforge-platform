use crate::{artwork, ui::*};
use gtk::{glib, prelude::*};
use pickforge_ui_tokens::DurationsMs;
use std::{cell::Cell, rc::Rc};

pub fn sample(key: &'static str, reduced: &gtk::Switch) -> gtk::Box {
    match key {
        "button" => buttons(),
        "field" => field(),
        "toggle" => toggle(),
        "selector" | "tabs" => selection(key == "tabs"),
        "panes" => panes(["Ideas", "Plans"]),
        "row" => inbox(),
        "expandable" => expandable(),
        "model" => model(),
        "steps" | "progress" => progress(key == "steps"),
        "retry" => retry(),
        "panel" => panel(),
        "decision" => decision(),
        "portrait" | "statue" | "lasca" => artwork::artwork(key, reduced),
        _ => unreachable!("unknown component {key}"),
    }
}

fn preview(widget: &impl IsA<gtk::Widget>) -> gtk::Box {
    let panel = column();
    panel.append(&stage(widget));
    panel
}

fn buttons() -> gtk::Box {
    let layout = flow();
    layout.set_halign(gtk::Align::Center);
    layout.set_column_spacing(12);
    layout.set_row_spacing(16);
    let status = label("", "muted");
    let count = Rc::new(Cell::new(0));
    let mut buttons = Vec::new();
    for (name, class) in [
        ("Primary", "primary"),
        ("Secondary", "secondary"),
        ("Ember", "ember"),
        ("Add", "circle"),
        ("Approve", "approval"),
    ] {
        let b = button(if name == "Add" { "+" } else { name }, class);
        b.set_halign(gtk::Align::Center);
        b.set_valign(gtk::Align::Center);
        b.update_property(&[gtk::accessible::Property::Label(name)]);
        let message = status.clone();
        let count = count.clone();
        b.connect_clicked(move |_| {
            count.set(count.get() + 1);
            message.set_text(&format!("{name} · {}", count.get()));
        });
        layout.append(&b);
        buttons.push(b);
    }
    let panel = preview(&layout);
    panel.append(&choices(&["Enabled", "Loading", "Disabled"], 0, move |i| {
        for b in &buttons {
            b.set_sensitive(i == 0);
            b.update_state(&[gtk::accessible::State::Busy(i == 1)]);
            if i == 1 {
                b.add_css_class("loading")
            } else {
                b.remove_css_class("loading")
            }
        }
    }));
    panel.append(&choices(&["Standard", "Compact", "Stage"], 0, move |i| {
        layout.set_css_classes(&[["standard", "compact", "large"][i]]);
    }));
    panel.append(&status);
    panel
}

fn input(name: &str) -> (gtk::Box, gtk::Entry) {
    let form = column();
    let title = label(name, "body");
    let entry = gtk::Entry::new();
    title.set_mnemonic_widget(Some(&entry));
    form.append(&title);
    form.append(&entry);
    (form, entry)
}

fn field() -> gtk::Box {
    let (form, entry) = input("Title");
    let message = label("", "muted");
    message.set_visible(false);
    form.append(&message);
    let submit = button("Validate", "primary");
    submit.set_halign(gtk::Align::Start);
    form.append(&submit);
    let validate = move |entry: &gtk::Entry| {
        let invalid = entry.text().trim().is_empty();
        message.set_visible(true);
        message.set_text(if invalid {
            "Enter a title"
        } else {
            "Valid title"
        });
        message.set_css_classes(&[if invalid { "error" } else { "muted" }]);
    };
    let checked = Rc::new(Cell::new(false));
    entry.connect_changed(glib::clone!(
        #[strong]
        checked,
        #[strong]
        validate,
        move |e| if checked.get() {
            validate(e)
        }
    ));
    entry.connect_activate(glib::clone!(
        #[weak]
        submit,
        move |_| submit.emit_clicked()
    ));
    submit.connect_clicked(move |_| {
        checked.set(true);
        validate(&entry)
    });
    preview(&form)
}

fn toggle() -> gtk::Box {
    let (line, toggle) = switch("Alerts");
    let panel = preview(&line);
    panel.append(&choices(&["Enabled", "Disabled"], 0, move |i| {
        toggle.set_sensitive(i == 0)
    }));
    panel
}

fn option(group: &gtk::FlowBox, i: usize) -> gtk::ToggleButton {
    group
        .child_at_index(i as i32)
        .unwrap()
        .child()
        .unwrap()
        .downcast()
        .unwrap()
}

fn selection(tabs: bool) -> gtk::Box {
    let names = ["All", "Open", "Done"];
    let counts = ["All   8", "Open   2", "Done   0"];
    let labels = if tabs {
        ["Inbox\n8 notes", "Pinned\n2 notes", "Archive\n0 notes"]
    } else {
        counts
    };
    let control = choices(&labels, 0, |_| {});
    if tabs {
        control.add_css_class("tabs");
    }
    control.set_halign(gtk::Align::Center);
    let panel = preview(&control);
    let mut modes = vec!["Enabled", "Disabled"];
    if !tabs {
        modes.push("No counts");
    }
    panel.append(&choices(&modes, 0, move |i| {
        control.set_sensitive(i != 1);
        for (index, text) in (if i == 2 { names } else { labels }).iter().enumerate() {
            option(&control, index).set_label(text);
        }
    }));
    panel
}

pub fn panes(names: [&'static str; 2]) -> gtk::Box {
    let layout = row();
    let drafts = gtk::Stack::new();
    drafts.set_hexpand(true);

    for name in names {
        drafts.add_named(&input(&format!("{name} draft")).0, Some(name));
    }
    let list = choices(
        &names,
        0,
        glib::clone!(
            #[weak]
            drafts,
            move |i| drafts.set_visible_child_name(names[i])
        ),
    );
    list.set_max_children_per_line(1);
    layout.append(&list);
    layout.append(&drafts);
    let panel = preview(&layout);
    let hide = button("Hide list", "secondary");
    hide.set_halign(gtk::Align::Start);
    hide.connect_clicked(move |b| {
        let visible = list.is_visible();
        list.set_visible(!visible);
        b.set_label(if visible { "Show list" } else { "Hide list" });
    });
    panel.append(&hide);
    panel
}

pub fn line(title: &str, action: &impl IsA<gtk::Widget>) -> gtk::Box {
    let line = row();
    let title = label(title, "body");
    title.set_hexpand(true);
    line.append(&title);
    line.append(action);
    line
}

fn inbox() -> gtk::Box {
    let inbox = button("", "nav");
    let value = label("8", "muted");
    let content = line("Inbox", &value);
    let subtitle = label("Unread notes", "muted");
    let group = column();
    group.set_spacing(4);
    group.append(&content);
    group.append(&subtitle);
    let line = row();
    let mark = artwork::mark();
    line.append(&mark);
    line.append(&group);
    inbox.set_child(Some(&line));
    inbox.connect_clicked(move |_| value.set_text(if value.text() == "8" { "0" } else { "8" }));
    let panel = preview(&inbox);
    panel.append(&choices(&["Full", "Simple", "Read only"], 0, move |i| {
        inbox.set_sensitive(i != 2);
        subtitle.set_visible(i != 1);
        mark.set_visible(i != 1);
    }));
    panel
}

fn expandable() -> gtk::Box {
    let group = column();
    let open = button("", "nav");
    let value = label("2  ⌄", "muted");
    open.set_child(Some(&line("Notes", &value)));
    let details = gtk::Revealer::builder()
        .transition_type(gtk::RevealerTransitionType::SlideDown)
        .transition_duration(DurationsMs::PANEL as u32)
        .child(&label(
            "Review the title\nCheck the keyboard shortcut",
            "body",
        ))
        .build();
    group.append(&open);
    group.append(&details);
    open.connect_clicked(move |b| {
        let show = !details.reveals_child();
        details.set_reveal_child(show);
        value.set_text(if show { "2  ⌃" } else { "2  ⌄" });
        b.update_state(&[gtk::accessible::State::Expanded(Some(show))]);
    });
    preview(&group)
}

fn model() -> gtk::Box {
    let group = column();
    let action = button("Download", "primary");
    let bar = gtk::ProgressBar::new();
    bar.set_fraction(0.45);
    bar.set_visible(false);
    let error = label("Download failed", "error");
    error.set_visible(false);
    group.append(&line("Small", &action));
    group.append(&error);
    group.append(&bar);
    let panel = preview(&group);
    let states = choices(
        &[
            "available",
            "selected",
            "disabled",
            "loading",
            "failed",
            "interrupted",
        ],
        0,
        glib::clone!(
            #[weak]
            action,
            move |i| {
                action.set_label(
                    [
                        "Download",
                        "Selected",
                        "Unavailable",
                        "Pause",
                        "Retry",
                        "Resume",
                    ][i],
                );
                action.set_sensitive(i != 1 && i != 2);
                bar.set_visible(i == 3 || i == 5);
                error.set_visible(i == 4);
                if i == 1 || i == 3 {
                    action.remove_css_class("primary")
                } else {
                    action.add_css_class("primary")
                }
            }
        ),
    );
    action.connect_clicked(glib::clone!(
        #[weak]
        states,
        move |_| {
            let next = if option(&states, 3).is_active() { 5 } else { 3 };
            option(&states, next).set_active(true);
        }
    ));
    panel.append(&states);
    panel
}

fn progress(steps: bool) -> gtk::Box {
    let track = row();
    track.set_homogeneous(true);
    let bars: Vec<_> = (0..if steps { 4 } else { 1 })
        .map(|_| {
            let bar = gtk::ProgressBar::new();
            track.append(&bar);
            bar
        })
        .collect();
    let panel = preview(&track);
    let value = Cell::new(1usize);
    let mode = Cell::new(0);
    let paint = move |level: Option<usize>, style: Option<usize>| {
        if let Some(v) = level {
            value.set(v);
        }
        let level = value.get();
        if let Some(s) = style {
            mode.set(s);
        }
        let style = mode.get();
        for (i, bar) in bars.iter().enumerate() {
            let current = i == level;
            let fraction = if !steps {
                level as f64 / 4.
            } else if current {
                0.5
            } else {
                if i < level { 1. } else { 0. }
            };
            bar.set_fraction(fraction);
            let class = match style {
                1 => "ember",
                2 if current => "blocked",
                _ => "marble",
            };
            bar.set_css_classes(&[class]);
        }
    };
    paint(None, None);
    let paint = Rc::new(paint);
    panel.append(&choices(
        &["0%", "25%", "50%", "75%", "100%"],
        1,
        glib::clone!(
            #[strong]
            paint,
            move |i| paint(Some(i), None)
        ),
    ));
    if steps {
        panel.append(&choices(&["Marble", "Ember", "Blocked"], 0, move |i| {
            paint(None, Some(i))
        }));
    }
    panel
}

fn retry() -> gtk::Box {
    let retry = button("Retry", "primary");
    let status = label("Connection lost", "body");
    let group = row();
    status.set_hexpand(true);
    group.append(&status);
    group.append(&retry);
    let panel = preview(&group);
    let mode = choices(
        &["Offline", "Online"],
        0,
        glib::clone!(
            #[weak]
            retry,
            move |i| {
                retry.set_visible(i == 0);
                status.set_text(if i == 0 {
                    "Connection lost"
                } else {
                    "Connected"
                });
            }
        ),
    );
    retry.connect_clicked(glib::clone!(
        #[weak]
        mode,
        move |_| option(&mode, 1).set_active(true)
    ));
    panel.append(&mode);
    panel
}

pub fn confirm(
    trigger: &gtk::Button,
    question: &str,
    accept: &str,
    answer: impl Fn(bool) + 'static,
) {
    let Some(window) = trigger.root().and_downcast::<gtk::Window>() else {
        return;
    };
    let dialog = gtk::Window::builder()
        .transient_for(&window)
        .modal(true)
        .destroy_with_parent(true)
        .title(question)
        .default_width(360)
        .build();
    let content = column();
    content.add_css_class("page");
    content.append(&artwork::avatar());
    content.append(&label(question, "subhead"));
    let controls = row();
    let cancel = button("Cancel", "secondary");
    let apply = button(accept, "primary");
    controls.append(&cancel);
    controls.append(&apply);
    content.append(&controls);
    dialog.set_child(Some(&content));
    let accepted = Rc::new(Cell::new(false));
    cancel.connect_clicked(glib::clone!(
        #[weak]
        dialog,
        move |_| dialog.close()
    ));
    apply.connect_clicked(glib::clone!(
        #[weak]
        dialog,
        #[strong]
        accepted,
        move |_| {
            accepted.set(true);
            dialog.close();
        }
    ));
    let keys = gtk::EventControllerKey::new();
    keys.connect_key_pressed(glib::clone!(
        #[weak]
        dialog,
        #[upgrade_or]
        glib::Propagation::Proceed,
        move |_, key, _, _| {
            if key == gtk::gdk::Key::Escape {
                dialog.close();
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        }
    ));
    dialog.add_controller(keys);
    dialog.connect_close_request(glib::clone!(
        #[weak]
        trigger,
        #[upgrade_or]
        glib::Propagation::Proceed,
        move |_| {
            trigger.grab_focus();
            answer(accepted.get());
            glib::Propagation::Proceed
        }
    ));
    dialog.present();
    cancel.grab_focus();
}

fn panel() -> gtk::Box {
    let trigger = button("Open panel", "primary");
    trigger.set_halign(gtk::Align::Center);
    let panel = preview(&trigger);
    let result = label("", "muted");
    panel.append(&result);
    trigger.connect_clicked(move |b| {
        confirm(
            b,
            "Keep this draft?",
            "Keep",
            glib::clone!(
                #[strong]
                result,
                move |yes| result.set_text(if yes { "Kept" } else { "Dismissed" })
            ),
        )
    });
    panel
}

fn decision() -> gtk::Box {
    let group = column();
    let full = column();
    group.append(&artwork::avatar());
    full.append(&label("30 seconds left", "muted"));
    full.set_visible(false);
    group.append(&full);
    group.append(&line("Draft", &label("1 of 2", "muted")));
    group.append(&label("Keep the changes to this draft?", "subhead"));
    let details = label("Title and summary", "muted");
    details.set_visible(false);
    group.append(&details);
    let actions = flow();
    let result = label("", "body");
    let replay = button("Replay", "secondary");
    replay.set_visible(false);
    for (name, outcome, class) in [
        ("Keep", "Kept", "approval"),
        ("Later", "Deferred", "secondary"),
    ] {
        let b = button(name, class);
        b.connect_clicked(glib::clone!(
            #[weak]
            actions,
            #[weak]
            result,
            #[weak]
            replay,
            move |_| {
                actions.set_visible(false);
                result.set_text(outcome);
                replay.set_visible(true);
                replay.grab_focus();
            }
        ));
        actions.append(&b);
    }
    group.append(&actions);
    let panel = preview(&group);
    panel.append(&choices(
        &["Card", "Full stage"],
        0,
        glib::clone!(
            #[weak]
            actions,
            #[weak]
            result,
            #[weak]
            replay,
            move |i| {
                details.set_visible(i == 1);
                full.set_visible(i == 1);
                result.set_text("");
                actions.set_visible(true);
                replay.set_visible(false);
            }
        ),
    ));
    panel.append(&result);
    panel.append(&replay);
    replay.connect_clicked(move |b| {
        result.set_text("");
        actions.set_visible(true);
        actions.child_focus(gtk::DirectionType::TabForward);
        b.set_visible(false)
    });
    panel
}

mod approved;
mod artwork;
mod download;
mod samples;
mod ui;

use gtk::{glib, prelude::*};
use std::rc::Rc;
use ui::*;

const ITEMS: [(&str, &str, &str, &str); 17] = [
    ("button", "Controls", "Buttons", "ForgeButton"),
    ("field", "Controls", "Text field", "ForgeField"),
    ("toggle", "Controls", "Toggle", "ForgeMarbleToggle"),
    (
        "selector",
        "Navigation",
        "Segmented selector",
        "ForgeMarbleSelector",
    ),
    ("tabs", "Navigation", "Underline tabs", "ForgeUnderlineTabs"),
    ("panes", "Navigation", "Two panes", "ForgeTwoPane"),
    ("row", "Lists", "Row", "ForgeRow"),
    (
        "expandable",
        "Lists",
        "Expandable row",
        "ForgeExpandableRow",
    ),
    ("model", "Lists", "Model row", "ForgeModelRow"),
    ("progress", "Feedback", "Progress", "ForgeProgress"),
    ("steps", "Feedback", "Step track", "ForgeStepTrack"),
    ("retry", "Feedback", "Retry", "ForgeRetry"),
    ("panel", "Decisions", "Panel", "ForgePanel"),
    (
        "decision",
        "Decisions",
        "Decision stage",
        "ForgeDecisionStage",
    ),
    ("portrait", "Artwork", "Portrait", "ForgePortrait"),
    ("statue", "Artwork", "Living statue", "ForgeLivingStatue"),
    ("lasca", "Artwork", "Lasca", "ForgeLasca"),
];
const CASES: [(&str, &str); 4] = [
    ("normal", "Daily use"),
    ("setup", "First setup"),
    ("block", "Wi-Fi loss"),
    ("fail", "Failure"),
];

fn main() -> glib::ExitCode {
    let args: Vec<_> = std::env::args().skip(1).collect();
    let page = match args.as_slice() {
        [] => Some((0, 0)),
        [flag, key] if flag == "--component" => {
            ITEMS.iter().position(|item| item.0 == key).map(|i| (0, i))
        }
        [flag, key] if flag == "--scenario" && key == "approved" => Some((3, 0)),
        [flag, key] if flag == "--scenario" => {
            CASES.iter().position(|item| item.0 == key).map(|i| (1, i))
        }
        _ => None,
    };
    let Some((section, index)) = page else {
        eprintln!(
            "Usage: pickforge-rust-gallery [--component {} | --scenario normal|setup|block|fail|approved]",
            ITEMS.map(|i| i.0).join("|")
        );
        return glib::ExitCode::FAILURE;
    };
    let app = gtk::Application::builder()
        .application_id("com.pickforge.Gallery")
        .flags(gtk::gio::ApplicationFlags::NON_UNIQUE)
        .build();
    app.connect_activate(move |app| open(app, section, index));
    app.run_with_args(&["pickforge-rust-gallery"])
}

struct Gallery {
    header: gtk::Box,
    tools: gtk::Box,
    picker: gtk::DropDown,
    rail: gtk::ScrolledWindow,
    content: gtk::ScrolledWindow,
    reduced: gtk::Switch,
    section: std::cell::Cell<usize>,
    case: std::cell::Cell<usize>,
    cancel: glib::WeakRef<gtk::Button>,
}

fn scroll(child: &impl IsA<gtk::Widget>) -> gtk::ScrolledWindow {
    gtk::ScrolledWindow::builder()
        .hscrollbar_policy(gtk::PolicyType::Never)
        .vexpand(true)
        .child(child)
        .build()
}

fn navigation(picker: &gtk::DropDown) -> gtk::ScrolledWindow {
    let list = gtk::Box::new(gtk::Orientation::Vertical, 0);
    list.add_css_class("rail");
    let mut last = "";
    for (i, (_, group, title, _)) in ITEMS.iter().enumerate() {
        if *group != last {
            let heading = label(&group.to_uppercase(), "caption");
            heading.set_margin_top(16);
            heading.set_margin_bottom(4);
            list.append(&heading);
            last = group;
        }
        let b = button(title, "nav");
        b.set_child(Some(&label(title, "body")));
        if picker.selected() as usize == i {
            b.set_state_flags(gtk::StateFlags::CHECKED, false);
        }
        b.connect_clicked(glib::clone!(
            #[weak]
            picker,
            move |_| picker.set_selected(i as u32)
        ));
        picker.connect_selected_notify(glib::clone!(
            #[weak]
            b,
            move |p| {
                if p.selected() as usize == i {
                    b.set_state_flags(gtk::StateFlags::CHECKED, false);
                } else {
                    b.unset_state_flags(gtk::StateFlags::CHECKED);
                }
            }
        ));
        list.append(&b);
    }
    let rail = scroll(&list);
    rail.set_width_request(232);
    rail
}

impl Gallery {
    fn resize(&self, width: i32) {
        let wide = width >= 896;
        self.header.set_orientation(if wide {
            gtk::Orientation::Horizontal
        } else {
            gtk::Orientation::Vertical
        });
        self.header.set_spacing(if wide { 48 } else { 8 });
        self.tools.set_width_request(if wide { 308 } else { -1 });

        let components = self.section.get() == 0;
        self.rail.set_visible(components && width >= 756);
        self.picker.set_visible(components && width < 756);
    }

    fn render(self: &Rc<Self>) {
        self.cancel.set(None);
        let page = column();
        page.set_valign(gtk::Align::Start);
        match self.section.get() {
            0 => {
                let (key, _, title, reference) = ITEMS[self.picker.selected() as usize];
                page.set_margin_top(16);
                page.set_spacing(8);
                page.append(&reference_line(reference));
                let heading = label(title, "title");
                heading.set_margin_bottom(16);
                page.append(&heading);
                page.append(&samples::sample(key, &self.reduced));
            }
            2 => {
                let (controls, action) = approved::demo();
                self.cancel.set(Some(&action));
                page.append(&controls);
            }
            section => {
                let full = section == 3;
                if full {
                    page.append(&label("Models", "title"));
                } else {
                    page.append(&label("LALIA", "caption"));
                    page.append(&label("Simulated download", "title"));
                }
                if !full {
                    let weak = Rc::downgrade(self);
                    page.append(&choices(&CASES.map(|c| c.1), self.case.get(), move |i| {
                        if let Some(gallery) = weak.upgrade() {
                            gallery.case.set(i);
                            gallery.render();
                        }
                    }));
                }
                let scenario = if full {
                    "all"
                } else {
                    CASES[self.case.get()].0
                };
                let (panel, action) = download::demo(scenario);
                self.cancel.set(Some(&action));
                page.append(&panel);
                if full {
                    page.append(&label("Conversations", "subhead"));
                    page.append(&samples::panes(["Calliope", "Hermes"]));
                }
            }
        }
        self.content.set_child(Some(&page));
        self.content.vadjustment().set_value(0.);
    }
}

fn motion_settings(page: &gtk::Box, reduced: &gtk::Switch) {
    let settings = gtk::Settings::default().unwrap();
    reduced.set_active(!settings.is_gtk_enable_animations());
    if reduced.is_active() {
        page.add_css_class("reduced");
    }
    reduced.connect_active_notify(glib::clone!(
        #[weak]
        page,
        move |s| {
            settings.set_gtk_enable_animations(!s.is_active());
            if s.is_active() {
                page.add_css_class("reduced")
            } else {
                page.remove_css_class("reduced")
            }
        }
    ));
}

fn track_width(window: &gtk::ApplicationWindow, gallery: &Rc<Gallery>) {
    // Hide the rail before GTK computes the minimum size for a requested resize.
    window.connect_default_width_notify(glib::clone!(
        #[weak]
        gallery,
        move |window| gallery.resize(window.default_width())
    ));
    // Tiling and maximizing can change the surface without changing the default size.
    window.connect_realize(glib::clone!(
        #[weak]
        gallery,
        move |window| {
            if let Some(surface) = window.surface() {
                surface.connect_layout(glib::clone!(
                    #[weak]
                    gallery,
                    move |_, width, _| {
                        gallery.resize(width);
                    }
                ));
            }
        }
    ));
}

fn build_header(window: &gtk::ApplicationWindow, gallery: &Rc<Gallery>, motion: &gtk::Box) {
    let sections = segments(
        &["Components 17", "In testing", "Approved", "Examples"],
        gallery.section.get(),
        glib::clone!(
            #[weak]
            gallery,
            #[weak]
            window,
            move |i| {
                gallery.section.set(i);
                gallery.resize(window.width());
                gallery.render();
            }
        ),
    );
    let reset = button("Reset", "secondary");
    reset.connect_clicked(glib::clone!(
        #[weak]
        gallery,
        move |_| gallery.render()
    ));
    gallery.reduced.set_hexpand(true);
    gallery.reduced.set_halign(gtk::Align::End);
    gallery.tools.set_hexpand(false);
    gallery.tools.append(motion);
    gallery.tools.append(&reset);
    gallery.header.append(&sections);
    gallery.header.append(&gallery.tools);
}

fn open(app: &gtk::Application, section: usize, index: usize) {
    style();
    let window = gtk::ApplicationWindow::builder()
        .application(app)
        .title("Pickforge Rust")
        .default_width(1080)
        .default_height(750)
        .build();
    let page = column();
    page.add_css_class("page");
    let picker = gtk::DropDown::from_strings(&ITEMS.map(|i| i.2));
    let (motion, reduced) = switch("Reduce motion");
    motion_settings(&page, &reduced);
    let gallery = Rc::new(Gallery {
        header: row(),
        tools: row(),
        rail: navigation(&picker),
        picker,
        content: scroll(&column()),
        reduced,
        section: section.into(),
        case: if section == 1 { index } else { 0 }.into(),
        cancel: glib::WeakRef::new(),
    });
    build_header(&window, &gallery, &motion);
    page.append(&gallery.header);
    page.append(&gallery.picker);
    let body = row();
    body.set_spacing(0);
    body.append(&gallery.rail);
    let divider = gtk::Separator::new(gtk::Orientation::Vertical);
    divider.set_margin_start(24);
    divider.set_margin_end(23);
    gallery
        .rail
        .bind_property("visible", &divider, "visible")
        .sync_create()
        .build();
    body.append(&divider);
    gallery.content.set_hexpand(true);
    body.append(&gallery.content);
    page.append(&body);
    if section == 0 {
        gallery.picker.set_selected(index as u32);
    }
    gallery.picker.connect_selected_notify(glib::clone!(
        #[weak]
        gallery,
        move |_| gallery.render()
    ));
    track_width(&window, &gallery);
    let keys = gtk::EventControllerKey::new();
    keys.connect_key_pressed(glib::clone!(
        #[strong]
        gallery,
        move |_, key, _, _| {
            if key == gtk::gdk::Key::Escape
                && let Some(b) = gallery.cancel.upgrade()
                && b.has_css_class("running")
            {
                b.emit_clicked();
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        }
    ));
    window.add_controller(keys);
    gallery.resize(window.default_width());
    gallery.render();
    // Center the page without adding the side gutters to the window minimum.
    let viewport = gtk::Overlay::new();
    viewport.add_overlay(&page);
    viewport.set_measure_overlay(&page, true);
    viewport.connect_get_child_position(|area, _| {
        let width = area.width().min(1160);
        Some(gtk::gdk::Rectangle::new(
            (area.width() - width) / 2,
            0,
            width,
            area.height(),
        ))
    });
    window.set_child(Some(&viewport));
    window.present();
}

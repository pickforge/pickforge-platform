use gtk::prelude::*;
use pickforge_ui_tokens::{Colors, DurationsMs, Radii, Spacing};
use std::rc::Rc;

pub fn column() -> gtk::Box {
    gtk::Box::new(gtk::Orientation::Vertical, Spacing::LG as i32)
}

pub fn row() -> gtk::Box {
    gtk::Box::new(gtk::Orientation::Horizontal, Spacing::SM as i32)
}

pub fn label(text: &str, class: &str) -> gtk::Label {
    let label = gtk::Label::builder()
        .label(text)
        .xalign(0.)
        .wrap(true)
        .build();
    label.add_css_class(class);
    label
}

pub fn button(text: &str, class: &str) -> gtk::Button {
    let b = gtk::Button::with_label(text);
    b.add_css_class(class);
    b.set_cursor_from_name(Some("pointer"));
    b
}

pub fn flow() -> gtk::FlowBox {
    gtk::FlowBox::builder()
        .selection_mode(gtk::SelectionMode::None)
        .min_children_per_line(1)
        .max_children_per_line(8)
        .column_spacing(8)
        .row_spacing(8)
        .build()
}

pub fn choices(labels: &[&str], selected: usize, change: impl Fn(usize) + 'static) -> gtk::FlowBox {
    let group = flow();
    let change = Rc::new(change);
    let mut first = None;
    for (i, text) in labels.iter().enumerate() {
        let b = gtk::ToggleButton::with_label(text);
        b.set_group(first.as_ref());
        first.get_or_insert_with(|| b.clone());
        b.set_active(i == selected);
        b.set_cursor_from_name(Some("pointer"));
        let change = change.clone();
        b.connect_toggled(move |b| {
            if b.is_active() {
                change(i)
            }
        });
        group.append(&b);
    }
    group
}

pub fn stage(child: &impl IsA<gtk::Widget>) -> gtk::Box {
    let stage = column();
    stage.set_height_request(140);
    stage.add_css_class("stage");
    child.set_valign(gtk::Align::Center);
    child.set_vexpand(true);
    stage.append(child);
    stage
}

pub fn switch(name: &str) -> (gtk::Box, gtk::Switch) {
    let line = row();
    let toggle = gtk::Switch::builder().valign(gtk::Align::Center).build();
    toggle.set_cursor_from_name(Some("pointer"));
    let text = label(name, "body");
    text.set_wrap(false);
    text.set_mnemonic_widget(Some(&toggle));
    let tap = gtk::GestureClick::new();
    let target = toggle.clone();
    tap.connect_released(move |_, _, _, _| {
        if target.is_sensitive() {
            target.set_active(!target.is_active())
        }
    });
    text.set_cursor_from_name(Some("pointer"));
    text.add_controller(tap);
    line.append(&text);
    line.append(&toggle);
    (line, toggle)
}

pub fn style() {
    let css = gtk::CssProvider::new();
    let mut source = String::new();
    for (name, color) in [
        ("ground", Colors::GROUND),
        ("ink", Colors::INK),
        ("muted", Colors::MUTED),
        ("surface", Colors::SURFACE_2),
        ("selection", Colors::SELECTION),
        ("field", Colors::FIELD),
        ("black", Colors::BRAND_BLACK),
        ("marble", Colors::MARBLE),
        ("ember", Colors::EMBER),
        ("error", Colors::ERROR),
        ("on_marble", Colors::ON_MARBLE),
        ("on_ember", Colors::ON_EMBER),
    ] {
        source.push_str(&format!(
            "@define-color pf_{name} #{:06x};\n",
            color.as_u32()
        ));
    }
    source.push_str(
        &include_str!("gallery.css")
            .replace("$press", &format!("{}ms", DurationsMs::PRESS))
            .replace("$card", &format!("{}px", Radii::CARD)),
    );
    css.load_from_string(&source);
    gtk::style_context_add_provider_for_display(
        &gtk::gdk::Display::default().unwrap(),
        &css,
        gtk::STYLE_PROVIDER_PRIORITY_APPLICATION,
    );
}

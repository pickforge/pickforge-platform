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

pub fn reference_line(name: &str) -> gtk::Box {
    let line = row();
    let reference = label(name, "reference");
    reference.set_hexpand(true);
    reference.set_wrap_mode(gtk::pango::WrapMode::WordChar);
    line.append(&reference);
    let caption = label("100 px", "measure");
    caption.set_wrap(false);
    line.append(&caption);

    // Keep one Cairo unit per logical pixel, independent of the display scale.
    let ruler = gtk::DrawingArea::builder()
        .content_width(100)
        .content_height(10)
        .halign(gtk::Align::End)
        .valign(gtk::Align::Center)
        .accessible_role(gtk::AccessibleRole::Presentation)
        .build();
    ruler.set_draw_func(|_, ctx, _, _| {
        let (r, g, b) = Colors::MUTED.as_f64_tuple();
        ctx.set_source_rgb(r, g, b);
        ctx.rectangle(0., 9., 100., 1.);
        for x in (0..100).step_by(10).chain([99]) {
            let height = match x {
                0 | 99 => 10.,
                50 => 7.,
                _ => 4.,
            };
            ctx.rectangle(f64::from(x), 10. - height, 1., height);
        }
        let _ = ctx.fill();
    });
    line.append(&ruler);
    line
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
    group.set_halign(gtk::Align::Start);
    toggles(labels, selected, change, |b| group.append(b));
    group
}

pub fn segments(
    labels: &[&str],
    selected: usize,
    change: impl Fn(usize) + 'static,
) -> gtk::ScrolledWindow {
    let strip = gtk::Box::new(gtk::Orientation::Horizontal, 0);
    strip.set_homogeneous(true);
    strip.add_css_class("segments");
    toggles(labels, selected, change, |b| strip.append(b));
    gtk::ScrolledWindow::builder()
        .hexpand(true)
        .vscrollbar_policy(gtk::PolicyType::Never)
        .hscrollbar_policy(gtk::PolicyType::Automatic)
        .propagate_natural_height(true)
        .child(&strip)
        .build()
}

fn toggles(
    labels: &[&str],
    selected: usize,
    change: impl Fn(usize) + 'static,
    append: impl Fn(&gtk::ToggleButton),
) {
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
        append(&b);
    }
}

pub fn stage(child: &impl IsA<gtk::Widget>) -> gtk::Box {
    let stage = column();
    stage.set_height_request(172);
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
        ("raised", Colors::SURFACE_1),
        ("group", Colors::GROUP),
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
    source.push_str(&pickforge_ui_tokens::controls::gtk_css());
    css.load_from_string(&source);
    gtk::style_context_add_provider_for_display(
        &gtk::gdk::Display::default().unwrap(),
        &css,
        gtk::STYLE_PROVIDER_PRIORITY_APPLICATION,
    );
}

use crate::ui::*;
use gtk::{cairo::Context, glib, prelude::*};
use pickforge_ui_tokens::{Colors, DurationsMs, Rgb, controls::*};
use std::{
    cell::{Cell, RefCell},
    f64::consts::{FRAC_PI_2, TAU},
    rc::Rc,
    time::{Duration, Instant},
};

fn reduced(widget: &impl IsA<gtk::Widget>) -> bool {
    !widget.settings().is_gtk_enable_animations()
}

fn color(ctx: &Context, rgb: Rgb) {
    let (r, g, b) = rgb.as_f64_tuple();
    ctx.set_source_rgb(r, g, b);
}

// A new interaction replaces the previous frame callback, keeping its visible value.
fn animate(area: &gtk::DrawingArea, duration: f32) -> impl Fn(Box<dyn Fn(f32)>) + use<> {
    let current = Cell::new(None::<gtk::TickCallbackId>);
    let area = area.clone();
    move |update| {
        if let Some(id) = current.take() {
            id.remove();
        }
        if reduced(&area) {
            update(1.);
            area.queue_draw();
            return;
        }
        let start = Instant::now();
        current.set(Some(area.add_tick_callback(move |area, _| {
            let t = if reduced(area) {
                1.
            } else {
                (start.elapsed().as_secs_f32() * 1000. / duration).min(1.)
            };
            update(t);
            area.queue_draw();
            glib::ControlFlow::from(t < 1.)
        })));
    }
}

fn layered(area: &gtk::DrawingArea, child: &impl IsA<gtk::Widget>) -> gtk::Overlay {
    let layer = gtk::Overlay::new();
    layer.set_child(Some(area));
    layer.add_overlay(child);
    layer.set_measure_overlay(child, true);
    layer
}

fn selector(names: [&str; 2], tabs: bool, change: impl Fn(bool) + 'static) -> gtk::Overlay {
    let strip = row();
    strip.set_spacing(0);
    strip.set_homogeneous(true);
    strip.add_css_class("options");
    let area = gtk::DrawingArea::new();
    let layer = layered(&area, &strip);
    if !tabs {
        layer.add_css_class("density");
    }
    let [a, b] = names.map(gtk::ToggleButton::with_label);
    b.set_group(Some(&a));
    a.set_active(true);
    for button in [&a, &b] {
        button.set_cursor_from_name(Some("pointer"));
        strip.append(button);
    }
    // Keep native sizing, focus and accessible names. Clip the same glyphs to
    // the moving pill so a partially covered word has contrast on both sides.
    let captions = [&a, &b].map(|button| {
        let label = button.child().unwrap().downcast::<gtk::Label>().unwrap();
        if !tabs {
            label.set_opacity(0.);
        }
        label
    });
    let bounds = Rc::new(Cell::new(Indicator::at(0)));
    let visible = bounds.clone();
    area.set_draw_func(move |_, ctx, w, h| {
        let Indicator { left, right } = visible.get();
        let unit = f64::from(w) * 0.5;
        let (x, end, h) = (
            f64::from(left) * unit,
            f64::from(right) * unit,
            f64::from(h),
        );
        color(ctx, Colors::MARBLE);
        if tabs {
            ctx.rectangle(x + 4., h - 3., end - x - 8., 3.);
        } else {
            let draw_captions = |ink: Rgb| {
                let [r, g, b] = ink.as_f32_array();
                let ink = gtk::gdk::RGBA::new(r, g, b, 1.);
                for (i, caption) in captions.iter().enumerate() {
                    let layout = caption.layout();
                    let (width, height) = layout.pixel_size();
                    let snapshot = gtk::Snapshot::new();
                    snapshot.append_layout(&layout, &ink);
                    if let Some(node) = snapshot.to_node() {
                        let _ = ctx.save();
                        ctx.translate(
                            (unit * (i as f64 + 0.5) - f64::from(width) / 2.).round(),
                            ((h - f64::from(height)) / 2.).round(),
                        );
                        node.draw(ctx);
                        let _ = ctx.restore();
                    }
                }
            };
            draw_captions(Colors::MUTED);
            let r = h / 2.;
            ctx.arc(end - r, r, r, -FRAC_PI_2, FRAC_PI_2);
            ctx.arc(x + r, r, r, FRAC_PI_2, 3. * FRAC_PI_2);
            ctx.clip();
            color(ctx, Colors::MARBLE);
            let _ = ctx.paint();
            draw_captions(Colors::ON_MARBLE);
            return;
        }
        let _ = ctx.fill();
    });
    let glide = animate(&area, DurationsMs::PANEL);
    b.connect_toggled(move |b| {
        let second = b.is_active();
        let start = bounds.get();
        let bounds = bounds.clone();
        glide(Box::new(move |t| {
            bounds.set(start.slide(second as usize, t))
        }));
        change(second);
    });
    layer
}

#[derive(Default)]
struct SwitchPaint {
    base: bool,
    // Preserve partially filled discs only until the newest one covers the row.
    waves: Vec<(bool, (f64, f64), f32)>,
    thumb: f64,
}

fn notifications() -> gtk::ToggleButton {
    let toggle = gtk::ToggleButton::builder()
        .accessible_role(gtk::AccessibleRole::Switch)
        .build();
    toggle.add_css_class("notify");
    toggle.update_state(&[gtk::accessible::State::Checked(
        gtk::AccessibleTristate::False,
    )]);
    toggle.set_overflow(gtk::Overflow::Hidden);
    toggle.set_cursor_from_name(Some("pointer"));
    let area = gtk::DrawingArea::new();
    let title = label("Notifications", "body");
    title.set_can_target(false);
    title.set_margin_start(16);
    title.set_margin_end(68);
    toggle.set_child(Some(&layered(&area, &title)));
    let point = Rc::new(Cell::new(None));
    let tap = gtk::GestureClick::new();
    tap.set_propagation_phase(gtk::PropagationPhase::Capture);
    let origin = point.clone();
    tap.connect_pressed(move |_, _, x, y| origin.set(Some((x, y))));
    let cancelled = point.clone();
    tap.connect_cancel(move |_, _| cancelled.set(None));
    let released = point.clone();
    tap.connect_released(move |_, _, _, _| {
        // Capture precedes the button's own release handler. Clear any
        // unconsumed press after it has had a chance to toggle.
        let released = released.clone();
        glib::idle_add_local_once(move || released.set(None));
    });
    toggle.add_controller(tap);
    let wave = animate(&area, DurationsMs::STATE);
    let state = Rc::new(RefCell::new(SwitchPaint::default()));
    let paint = state.clone();
    area.set_draw_func(move |_, ctx, w, h| {
        let paint = paint.borrow();
        let on = paint.waves.last().map_or(paint.base, |wave| wave.0);
        let (w, h) = (f64::from(w), f64::from(h));
        let fill = |on| {
            if on {
                Colors::SURFACE_1
            } else {
                Colors::GROUND
            }
        };
        color(ctx, fill(paint.base));
        let _ = ctx.paint();
        for &(active, at, t) in &paint.waves {
            color(ctx, fill(active));
            ctx.arc(at.0, at.1, reveal_radius((w, h), at, t), 0., TAU);
            let _ = ctx.fill();
        }
        let x = w - 46.;
        let y = h / 2.;
        color(ctx, if on { Colors::MARBLE } else { Colors::GROUP });
        ctx.set_line_width(24.);
        ctx.set_line_cap(gtk::cairo::LineCap::Round);
        ctx.move_to(x, y);
        ctx.line_to(x + 18., y);
        let _ = ctx.stroke();
        color(ctx, if on { Colors::GROUND } else { Colors::MUTED });
        ctx.arc(x + 18. * paint.thumb, y, 9., 0., TAU);
        let _ = ctx.fill();
    });
    toggle.connect_toggled(move |b| {
        let on = b.is_active();
        b.update_state(&[gtk::accessible::State::Checked(if on {
            gtk::AccessibleTristate::True
        } else {
            gtk::AccessibleTristate::False
        })]);
        let at = point
            .take()
            .unwrap_or((f64::from(b.width()) / 2., f64::from(b.height()) / 2.));
        let state = state.clone();
        let from = state.borrow().thumb;
        state.borrow_mut().waves.push((on, at, 0.));
        wave(Box::new(move |t| {
            let mut paint = state.borrow_mut();
            paint.thumb =
                from + (f64::from(on) - from) * f64::from(pickforge_ui_tokens::ease_forge(t));
            if t >= 1. {
                paint.base = on;
                paint.waves.clear();
            } else if let Some(last) = paint.waves.last_mut() {
                last.2 = t;
            }
        }));
    });
    toggle
}

fn name_field() -> (gtk::Overlay, gtk::Entry, gtk::Label) {
    let name = gtk::Entry::builder().text("Calíope").build();
    let field = gtk::Overlay::new();
    field.set_child(Some(&name));
    let caption = label("Name", "floating");
    caption.set_mnemonic_widget(Some(&name));
    caption.set_can_target(false);
    caption.set_valign(gtk::Align::Start);
    field.add_overlay(&caption);
    let error = label("Name is required", "error");
    error.set_visible(false);
    name.connect_changed(glib::clone!(
        #[weak]
        error,
        #[weak]
        caption,
        move |entry| {
            error.set_visible(false);
            entry.remove_css_class("invalid");
            if entry.text().is_empty() {
                caption.add_css_class("empty")
            } else {
                caption.remove_css_class("empty")
            }
        }
    ));
    (field, name, error)
}

fn general() -> gtk::Box {
    let form = column();

    let (field, name, error) = name_field();
    let toggle = notifications();
    let actions = row();
    actions.set_homogeneous(true);
    let save = button("Save", "primary");
    let cancel = button("Cancel", "secondary");
    actions.append(&save);
    actions.append(&cancel);
    form.append(&field);
    form.append(&error);
    form.append(&toggle);
    form.append(&actions);
    let saved = Rc::new(RefCell::new((name.text(), false)));
    name.connect_activate(glib::clone!(
        #[weak]
        save,
        move |_| if save.is_sensitive() {
            save.emit_clicked()
        }
    ));
    for (action, other, saving) in [(&save, &cancel, true), (&cancel, &save, false)] {
        let saved = saved.clone();
        action.connect_clicked(glib::clone!(
            #[weak]
            name,
            #[weak]
            toggle,
            #[weak]
            error,
            #[weak]
            other,
            move |active| {
                if !active.is_sensitive() {
                    return;
                }
                if saving && name.text().trim().is_empty() {
                    name.add_css_class("invalid");
                    error.set_visible(true);
                    name.grab_focus();
                    return;
                }
                if saving {
                    saved.replace((name.text(), toggle.is_active()));
                } else {
                    let (text, on) = &*saved.borrow();
                    error.set_visible(false);
                    name.remove_css_class("invalid");
                    name.set_text(text);
                    toggle.set_active(*on);
                }
                active.set_label(if saving { "Saving…" } else { "Cancelling…" });
                name.set_sensitive(false);
                toggle.set_sensitive(false);
                active.add_css_class("feedback");
                active.set_sensitive(false);
                other.set_sensitive(false);
                glib::spawn_future_local(glib::clone!(
                    #[weak]
                    active,
                    #[weak]
                    other,
                    #[weak]
                    name,
                    #[weak]
                    toggle,
                    async move {
                        glib::timeout_future(Duration::from_millis(700)).await;
                        active.set_label(if saving { "Saved" } else { "Cancelled" });
                        glib::timeout_future(Duration::from_millis(850)).await;
                        active.set_label(if saving { "Save" } else { "Cancel" });
                        name.set_sensitive(true);
                        toggle.set_sensitive(true);
                        active.remove_css_class("feedback");
                        active.set_sensitive(true);
                        other.set_sensitive(true);
                    }
                ));
            }
        ));
    }
    form
}

fn draw_ring(ctx: &Context, p: ProgressRing) {
    ctx.set_line_width(3.);
    ctx.set_line_cap(gtk::cairo::LineCap::Round);
    color(ctx, Colors::GROUP);
    ctx.arc(23., 23., 21., 0., TAU);
    let _ = ctx.stroke();
    color(ctx, Colors::MARBLE);
    if p.sweep_radians > 0. {
        ctx.arc(23., 23., 21., -FRAC_PI_2, p.sweep_radians - FRAC_PI_2);
        let _ = ctx.stroke();
    }
    if p.percent < 100 {
        ctx.arc(23., 23., 8., 0., TAU);
        let _ = ctx.fill();
        color(ctx, Colors::GROUND);
        ctx.arc(29., 29., 4.5, 0., TAU);
        let _ = ctx.fill();
        color(ctx, Colors::EMBER);
        ctx.arc(29., 29., 2.8, 0., TAU);
        let _ = ctx.fill();
    } else {
        let [a, b] = p.check;
        ctx.move_to(14., 23.);
        ctx.line_to(14. + 6. * a, 23. + 6. * a);
        if b > 0. {
            ctx.line_to(20. + 12. * b, 29. - 13. * b);
        }
        let _ = ctx.stroke();
    }
}

fn downloads() -> (gtk::Box, gtk::Button) {
    let panel = row();
    panel.set_spacing(Density::Original.gap() as i32);
    let ring = gtk::DrawingArea::builder()
        .content_width(46)
        .content_height(46)
        .valign(gtk::Align::Center)
        .build();
    let info = column();
    info.set_hexpand(true);
    info.set_spacing(4);
    let status = label("466 MB", "muted");
    info.append(&label("Lalia Small", "body"));
    info.append(&status);
    let action = button("Download", "primary");
    action.set_valign(gtk::Align::Center);
    action.set_width_request(108);
    panel.set_valign(gtk::Align::Start);
    panel.append(&ring);
    panel.append(&info);
    panel.append(&action);
    let progress = Rc::new(Cell::new(ProgressRing::new(0., 0., false)));
    let frame = progress.clone();
    ring.set_draw_func(move |_, ctx, _, _| {
        draw_ring(ctx, frame.get());
    });
    let job = Rc::new(Cell::new(None::<glib::SourceId>));
    action.connect_clicked(glib::clone!(
        #[weak]
        ring,
        #[weak]
        status,
        move |button| {
            if let Some(id) = job.take() {
                id.remove();
            }
            progress.set(ProgressRing::new(0., 0., false));
            ring.queue_draw();
            if button.has_css_class("running") {
                button.remove_css_class("running");
                button.add_css_class("primary");
                button.set_label("Download");
                status.set_text("466 MB");
                return;
            }
            button.add_css_class("running");
            button.remove_css_class("primary");
            button.set_label("Cancel");
            let start = Instant::now();
            let timer = glib::timeout_add_local(
                Duration::from_millis(20),
                glib::clone!(
                    #[weak]
                    button,
                    #[weak]
                    status,
                    #[weak]
                    ring,
                    #[strong]
                    progress,
                    #[strong]
                    job,
                    #[upgrade_or]
                    glib::ControlFlow::Break,
                    move || {
                        let elapsed = start.elapsed().as_secs_f64();
                        let fraction = (elapsed / 4.).min(1.);
                        let frame = ProgressRing::new(
                            fraction,
                            ((elapsed - 4.) * 1000.) as f32,
                            reduced(&ring),
                        );
                        progress.set(frame);
                        ring.queue_draw();
                        status.set_text(&format!(
                            "{}% · {} / 466 MB",
                            frame.percent,
                            (fraction * 466.) as u32
                        ));
                        if frame.percent == 100 {
                            button.remove_css_class("running");
                            button.add_css_class("primary");
                            button.set_label("Replay");
                            if frame.check[1] >= 1. {
                                job.take();
                                return glib::ControlFlow::Break;
                            }
                        }
                        glib::ControlFlow::Continue
                    }
                ),
            );
            job.set(Some(timer));
        }
    ));
    (panel, action)
}

pub fn demo() -> (gtk::Overlay, gtk::Button) {
    let controls = column();
    controls.add_css_class("pf-controls");
    controls.append(&label("Controls", "title"));
    let form = general();
    let (download, action) = downloads();
    let pages = gtk::Stack::new();
    pages.add_named(&form, Some("general"));
    pages.add_named(&download, Some("downloads"));
    let density = selector(
        ["Original", "Compact"],
        false,
        glib::clone!(
            #[weak]
            controls,
            #[weak]
            form,
            #[weak]
            download,
            move |small| {
                let scale = if small {
                    controls.add_css_class("dense");
                    Density::Compact
                } else {
                    controls.remove_css_class("dense");
                    Density::Original
                };
                for group in [&controls, &form, &download] {
                    group.set_spacing(scale.gap() as i32);
                }
            }
        ),
    );
    controls.append(&density);
    controls.append(&selector(
        ["General", "Downloads"],
        true,
        glib::clone!(
            #[weak]
            pages,
            move |second| {
                pages.set_visible_child_name(if second { "downloads" } else { "general" });
            }
        ),
    ));
    controls.append(&pages);
    let center = gtk::Overlay::new();
    center.add_css_class("control-host");
    center.add_overlay(&controls);
    center.set_measure_overlay(&controls, true);
    center.connect_get_child_position(|area, _| {
        let width = area.width().min(520);
        Some(gtk::gdk::Rectangle::new(
            (area.width() - width) / 2,
            0,
            width,
            area.height(),
        ))
    });
    (center, action)
}

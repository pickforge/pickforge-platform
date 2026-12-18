use std::{cell::Cell, f64::consts::TAU, rc::Rc, time::Duration};

use gtk::{cairo, glib, prelude::*};
use image::{GrayImage, imageops::FilterType};
use pickforge_ui_tokens::{BAYER_4X4, BustState, BustState::*, Colors, DurationsMs, Rgb};

use crate::{choices, column, stage};

const CALLIOPE: &[u8] =
    include_bytes!("../../../packages/flutter_brand/example/assets/bust-caliope.jpg");
const SPEAKING: &[u8] =
    include_bytes!("../../../packages/flutter_brand/example/assets/bust-caliope-falando.jpg");
const POSES: [BustState; 6] = [Idle, Thinking, Writing, NeedsYou, Error, Sleeping];
const LABELS: [&str; 6] = [
    "Idle",
    "Thinking",
    "Writing",
    "Needs you",
    "Error",
    "Sleeping",
];

fn canvas(width: i32, height: i32) -> gtk::DrawingArea {
    gtk::DrawingArea::builder()
        .content_width(width)
        .content_height(height)
        .halign(gtk::Align::Center)
        .valign(gtk::Align::Center)
        .accessible_role(gtk::AccessibleRole::Img)
        .build()
}

pub fn avatar() -> gtk::DrawingArea {
    let area = canvas(90, 108);
    area.update_property(&[gtk::accessible::Property::Label("Calliope")]);
    let img = bust(CALLIOPE, false);
    area.set_draw_func(move |_, ctx, w, h| {
        ctx.translate(w as f64 / 2., h as f64 / 2.);
        ctx.scale(0.75, 0.75);
        render_bust(ctx, &img, NeedsYou, 0., false);
    });
    area
}

pub fn artwork(kind: &'static str, reduced: &gtk::Switch) -> gtk::Box {
    let panel = column();
    let area = canvas(144, 144);
    let player = Rc::new(Player {
        area: area.clone(),
        kind,
        pose: Cell::new(Idle),
        active: Cell::new(true),
        small: Cell::new(false),
        reduced: reduced.clone(),
        handler: Cell::new(None),
        tick: Cell::new(None),
        frame: Cell::new(0),
        completing: Cell::new(false),
    });
    let busts =
        (kind != "lasca").then(|| [CALLIOPE, SPEAKING].map(|bytes| bust(bytes, kind == "statue")));
    area.set_draw_func(glib::clone!(
        #[weak]
        player,
        move |_, ctx, w, h| {
            ctx.translate(w as f64 / 2., h as f64 / 2.);
            player.paint(ctx, busts.as_ref());
        }
    ));
    area.connect_map(glib::clone!(
        #[weak]
        player,
        move |_| player.refresh()
    ));
    area.connect_unmap(glib::clone!(
        #[weak]
        player,
        move |_| player.stop()
    ));
    let handler = reduced.connect_active_notify(glib::clone!(
        #[weak]
        player,
        move |_| player.refresh()
    ));
    player.handler.set(Some(handler));

    panel.append(&stage(&area));
    let p = player.clone();
    panel.append(&choices(&LABELS, 0, move |i| {
        let previous = p.pose.replace(POSES[i]);
        p.completing
            .set(kind == "statue" && POSES[i] == Idle && matches!(previous, Thinking | Writing));
        p.frame.set(0);
        p.refresh();
    }));
    let p = player.clone();
    panel.append(&choices(&["Active", "Paused"], 0, move |i| {
        p.active.set(i == 0);
        p.refresh();
    }));
    if kind == "lasca" {
        panel.append(&choices(&["Large", "Small"], 0, move |i| {
            player.small.set(i == 1);
            player.refresh();
        }));
    }
    panel
}

struct Player {
    area: gtk::DrawingArea,
    kind: &'static str,
    pose: Cell<BustState>,
    active: Cell<bool>,
    small: Cell<bool>,
    reduced: gtk::Switch,
    handler: Cell<Option<glib::SignalHandlerId>>,
    tick: Cell<Option<glib::SourceId>>,
    frame: Cell<u32>,
    completing: Cell<bool>,
}

impl Drop for Player {
    fn drop(&mut self) {
        self.stop();
        if let Some(handler) = self.handler.take() {
            self.reduced.disconnect(handler);
        }
    }
}

impl Player {
    fn stop(&self) {
        if let Some(tick) = self.tick.take() {
            tick.remove();
        }
    }

    fn refresh(self: &Rc<Self>) {
        self.stop();
        if self.reduced.is_active() {
            self.completing.set(false);
        }
        self.area.queue_draw();
        let name = if self.kind == "lasca" {
            "Lasca"
        } else {
            "Calliope"
        };
        let label = format!("{name}, {}", self.pose.get().label());
        self.area
            .update_property(&[gtk::accessible::Property::Label(&label)]);
        if !self.running() {
            return;
        }
        let weak = Rc::downgrade(self);
        let delay = Duration::from_millis(DurationsMs::BUST_STEP_MS as u64);
        self.tick.set(Some(glib::timeout_add_local(delay, move || {
            let Some(p) = weak.upgrade() else {
                return glib::ControlFlow::Break;
            };
            p.frame.set(p.frame.get() + 1);
            p.area.queue_draw();
            if p.running() {
                glib::ControlFlow::Continue
            } else {
                p.tick.take();
                glib::ControlFlow::Break
            }
        })));
    }

    fn running(&self) -> bool {
        if !self.area.is_mapped()
            || !self.active.get()
            || self.reduced.is_active()
            || self.small.get()
        {
            return false;
        }
        let statue = self.kind == "statue";
        match self.pose.get() {
            Idle if self.completing.get() => self.frame.get() < 8,
            Idle | Sleeping => !statue,
            Error => self.frame.get() < if statue { 8 } else { 6 },
            _ => true,
        }
    }

    fn paint(&self, ctx: &cairo::Context, busts: Option<&[GrayImage; 2]>) {
        let pose = self.pose.get();
        let reduced = self.reduced.is_active();
        let frame = if reduced { 0 } else { self.frame.get() };
        let t = frame as f64 / DurationsMs::BUST_FPS as f64;
        let Some(busts) = busts else {
            lasca(ctx, pose, t, self.small.get());
            return;
        };
        let statue = self.kind == "statue";
        let working = statue && matches!(pose, Thinking | Writing);
        if working {
            orbit(ctx, t, reduced, false);
        }
        let _ = ctx.save();
        if !statue || !reduced {
            transform(ctx, pose, t, statue);
        }
        let talking = !reduced && matches!(frame % 8, 0 | 2 | 3 | 5);
        let image = &busts[usize::from(pose == Writing && (!statue || talking))];
        render_bust(ctx, image, pose, t, statue);
        let _ = ctx.restore();
        if working {
            orbit(ctx, t, reduced, true);
        }
        if self.completing.get() && t < 0.9 {
            let k = pickforge_ui_tokens::ease_forge((t / 0.9) as f32) as f64;
            let (r, g, b) = Colors::MARBLE.as_f64_tuple();
            ctx.set_source_rgba(r, g, b, 0.72 * (1. - k));
            ctx.arc(0., 3., 49. + 20. * k, 0., TAU);
            let _ = ctx.stroke();
        }
    }
}

// Draw the far half first so Calliope can occlude the orbit.
fn orbit(ctx: &cairo::Context, t: f64, reduced: bool, front: bool) {
    let _ = ctx.save();
    ctx.translate(0., 11.5);
    ctx.rotate(-0.314);
    let (phase, span) = if reduced { (0.95, 1.85) } else { (3. * t, 3.) };
    let (r, g, b) = Colors::EMBER.as_f64_tuple();
    for i in 0..=60 {
        let k = i as f64 / 60.;
        let angle = phase - span * (1. - k);
        if (angle.sin() >= 0.) != front {
            continue;
        }
        ctx.set_source_rgba(r, g, b, k * 0.85);
        ctx.arc(
            64.8 * angle.cos(),
            24.5 * angle.sin(),
            0.7 + 1.8 * k,
            0.,
            TAU,
        );
        let _ = ctx.fill();
    }
    let _ = ctx.restore();
}

fn bust(bytes: &[u8], statue: bool) -> GrayImage {
    let mut image = image::load_from_memory(bytes).expect("embedded Calliope JPEG");
    let width = if statue {
        image = image.crop_imm(0, 0, image.width(), image.width());
        144
    } else {
        120
    };
    image
        .resize_exact(width, 144, FilterType::Triangle)
        .to_luma8()
}

fn transform(ctx: &cairo::Context, pose: BustState, t: f64, statue: bool) {
    let (angle, y, scale): (f64, _, _) = match pose {
        Thinking | Writing if statue => (
            -3.8 + 3.4 * (2.5 * t).sin(),
            -2.8 * (2.5 * t + 0.6).sin(),
            1.,
        ),
        NeedsYou if statue => (4.16, -4.3 + (2.2 * t).sin(), 1.02),
        Idle if statue => return,
        Thinking => (-2.5, 2.4, 1.),
        Sleeping => (4., 6. + t.sin(), 0.98),
        NeedsYou => (0., -2.4, 1.04),
        Writing => (0., (6. * t).sin(), 1.01),
        Error => (0., 0., 1.),
        Idle => (0., (2. * t).sin(), 1.),
    };
    let x = if pose == Error && t < 0.9 {
        6.5 * (20. * t).sin() * (-5. * t).exp()
    } else {
        0.
    };
    ctx.translate(x, y);
    ctx.rotate(angle.to_radians());
    ctx.scale(scale, scale);
}

fn color(ctx: &cairo::Context, rgb: Rgb) {
    let (r, g, b) = rgb.as_f64_tuple();
    ctx.set_source_rgb(r, g, b);
}

fn light(pose: BustState, t: f64, chip: bool) -> (f64, f64, f64) {
    let pulse = (2. * t).sin();
    let offset = match pose {
        _ if chip => 14. * pulse,
        Thinking => 55. * pulse,
        Writing => 10. * pulse,
        NeedsYou => 0.,
        _ => 22. * t.sin(),
    };
    let az = if chip {
        225.
    } else {
        pose.static_azimuth_deg() as f64
    };
    let (dy, dx) = (az + offset).to_radians().sin_cos();
    let gain = match pose {
        Error => 0.6,
        Sleeping => 0.62 + 0.06 * t.sin(),
        _ => 1.,
    };
    (dx, dy, gain)
}

pub fn mark() -> gtk::DrawingArea {
    let area = canvas(32, 32);
    area.set_draw_func(|_, ctx, w, h| {
        ctx.translate(w as f64 / 2., h as f64 / 2.);
        ctx.scale(2. / 3., 2. / 3.);
        lasca(ctx, Idle, 0., true);
    });
    area
}

fn lasca(ctx: &cairo::Context, pose: BustState, t: f64, small: bool) {
    let size = if small { 48 } else { 104 };
    let (dx, dy, gain) = light(pose, t, true);
    let step = 48. / size as f64;
    ctx.translate(-(size as f64) / 2., -(size as f64) / 2.);
    color(ctx, Colors::MARBLE);
    for j in 0..size {
        for i in 0..size {
            let x = (i as f64 + 0.5) * step;
            let y = (j as f64 + 0.5) * step;
            let inside = (x - 22.5).hypot(y - 22.5) < 18. && (x - 36.).hypot(y - 36.) > 10.5;
            let intensity = 0.82 * gain * (0.8 + dx * (x / 48. - 0.5) + dy * (y / 48. - 0.5));
            if inside && (small || intensity > threshold(i, j)) {
                ctx.rectangle(i as f64, j as f64, 1., 1.);
            }
        }
    }
    let _ = ctx.fill();
    color(ctx, Colors::EMBER);
    let pulse = if small { 0. } else { 0.015 * (2. * t).sin() };
    ctx.arc(36.5 / step, 36.5 / step, 6.5 * (1. + pulse) / step, 0., TAU);
    let _ = ctx.fill();
}

fn threshold(x: usize, y: usize) -> f64 {
    BAYER_4X4[(y % 4) * 4 + x % 4] as f64
}

fn statue_pixel(
    img: &GrayImage,
    idx: usize,
    lum: f64,
    gain: f64,
    bounce: f64,
    reach: usize,
) -> [u8; 4] {
    let width = img.width() as usize;
    let i = idx % width;
    let y = ((idx / width) as f64 + 0.5) / img.height() as f64;
    let gradient = if i == 0 {
        0.
    } else {
        (img.as_raw()[idx] as f64 - img.as_raw()[idx - 1] as f64) / 255.
    };
    let tone = ((lum + gradient * 0.45) * gain).clamp(0., 1.);
    let ember = if bounce > 0. {
        let edge = img.as_raw()[idx + 1..=idx + reach.min(width - i - 1)]
            .iter()
            .position(|g| *g < 12)
            .unwrap_or(reach);
        bounce * (1. - edge as f64 / reach as f64)
    } else {
        0.
    };
    let alpha = ((1. - y) / 0.14).min(1.) * (lum / 0.075).min(1.);
    rgba(tone, ember, alpha)
}

fn ember_glow(pose: BustState, t: f64) -> f64 {
    let pulse = (2. * t).sin();
    pose.static_ember_glow() as f64
        + match pose {
            Thinking => 0.1 * pulse,
            NeedsYou => 0.18 * pulse,
            _ => 0.,
        }
}

fn render_bust(ctx: &cairo::Context, img: &GrayImage, pose: BustState, t: f64, statue: bool) {
    let width = img.width() as usize;
    let (dx, dy, gain) = light(pose, t, false);
    let glow = ember_glow(pose, t);
    let reach = ((0.01 + 0.055 * glow) * width as f64).ceil() as usize;
    let mut data = vec![0u8; img.len() * 4];
    let bounce = glow * (0.95 + 0.15 * (2.6 * t).sin());
    for (idx, &gray) in img.iter().enumerate() {
        // JPEG ringing near the silhouette should never light up as an ember.
        if gray < 12 {
            continue;
        }
        let (i, j) = (idx % width, idx / width);
        let x = (i as f64 + 0.5) / width as f64;
        let y = (j as f64 + 0.5) / 144.;
        let rim = glow > 0. && x > 0.5 && (i + reach >= width || img.as_raw()[idx + reach] < 8);
        let lum = gray as f64 / 255.;
        let pixel = if statue {
            statue_pixel(img, idx, lum, gain, if rim { bounce } else { 0. }, reach)
        } else if rim {
            rgba(0., 1., 1.)
        } else if lum * gain * (0.8 + dx * (x - 0.5) + dy * (y - 0.5)) > threshold(i, j) {
            rgba(1., 0., 1.)
        } else {
            continue;
        };
        data[4 * idx..4 * idx + 4].copy_from_slice(&pixel);
    }
    if let Ok(surface) = cairo::ImageSurface::create_for_data(
        data,
        cairo::Format::ARgb32,
        width as i32,
        144,
        width as i32 * 4,
    ) {
        let _ = ctx.set_source_surface(&surface, -(width as f64) / 2., -72.);
        ctx.source().set_filter(cairo::Filter::Nearest);
        let _ = ctx.paint();
    }
}

// Cairo's ARgb32 stores premultiplied channels in native byte order.
fn rgba(tone: f64, glow: f64, alpha: f64) -> [u8; 4] {
    let glow = glow.clamp(0., 1.);
    let channel = |marble: u8, ember: u8| {
        ((marble as f64 * tone * (1. - glow) + ember as f64 * glow) * alpha) as u8
    };
    let m = Colors::MARBLE;
    let e = Colors::EMBER;
    u32::from_be_bytes([
        (255. * alpha) as u8,
        channel(m.r, e.r),
        channel(m.g, e.g),
        channel(m.b, e.b),
    ])
    .to_ne_bytes()
}

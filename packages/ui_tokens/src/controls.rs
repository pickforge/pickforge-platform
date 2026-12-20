//! Opt-in control geometry in logical pixels. Hosts own widgets, clocks and input.
use crate::{DurationsMs, Radii, Spacing, ease_forge};

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Density {
    #[default]
    Original,
    Compact,
}

impl Density {
    pub const fn gap(self) -> f32 {
        match self {
            Self::Original => Spacing::LG,
            Self::Compact => Spacing::MD,
        }
    }

    /// Base size before applying the user's text scale.
    pub const fn body(self) -> f32 {
        match self {
            Self::Original => 16.,
            Self::Compact => 15.,
        }
    }

    pub fn target(self, content_height: f32) -> f32 {
        (content_height + self.gap() * 2.).max(Spacing::TOUCH_MIN)
    }
}

/// GTK 4 rules scoped to `.pf-controls`. Load after the host's palette.
/// Inherit a 15px-equivalent base font. Add `.dense` for Compact and
/// `.reduced` on an ancestor to disable decorative motion.
/// See the crate README for color aliases and widget structure.
pub fn gtk_css() -> String {
    include_str!("controls.css")
        .replace(
            "$original",
            &format!("{}em", Density::Original.body() / 15.),
        )
        .replace("$compact", &format!("{}em", Density::Compact.body() / 15.))
        .replace(
            "$target",
            &format!("{}px", Density::Original.target(Density::Original.body())),
        )
        .replace(
            "$field",
            &format!("{}px", Density::Original.target(26.) - 22.),
        )
        .replace(
            "$tight",
            &format!("{}px", Density::Compact.target(26.) - 22.),
        )
        .replace("$radius", &format!("{}px", Radii::COMMAND))
        .replace("$press", &format!("{}ms", DurationsMs::PRESS))
        .replace("$state", &format!("{}ms", DurationsMs::STATE))
}

/// Indicator edges in equal-width item units. Start each move at the last drawn bounds.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Indicator {
    pub left: f32,
    pub right: f32,
}

impl Indicator {
    pub fn at(index: usize) -> Self {
        Self {
            left: index as f32,
            right: index as f32 + 1.,
        }
    }

    pub fn slide(self, index: usize, fraction: f32) -> Self {
        let dest = Self::at(index);
        let t = ease_forge(fraction);
        // The leading edge moves first. Both edges settle at the same time.
        let fast = t * (2. - t);
        let (l, r) = if dest.left > self.left {
            (t, fast)
        } else {
            (fast, t)
        };
        Self {
            left: self.left + (dest.left - self.left) * l,
            right: self.right + (dest.right - self.right) * r,
        }
    }
}

/// Radius of a switch fill expanding from a local pointer position to the farthest corner.
pub fn reveal_radius(size: (f64, f64), point: (f64, f64), fraction: f32) -> f64 {
    let x = point.0.max(size.0 - point.0);
    let y = point.1.max(size.1 - point.1);
    x.hypot(y) * f64::from(ease_forge(fraction))
}

/// Determinate ring and two-stroke check. Completion time starts when progress reaches one.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ProgressRing {
    pub sweep_radians: f64,
    pub percent: u8,
    pub check: [f64; 2],
}

impl ProgressRing {
    pub fn new(fraction: f64, completed_ms: f32, reduced: bool) -> Self {
        let progress = fraction.clamp(0., 1.);
        let t = if progress < 1. {
            0.
        } else if reduced {
            1.
        } else {
            f64::from(ease_forge(completed_ms / DurationsMs::PANEL))
        };
        Self {
            sweep_radians: progress * std::f64::consts::TAU,
            percent: (100. * progress) as u8,
            check: [(3. * t).min(1.), ((3. * t - 1.) / 2.).max(0.)],
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reversing_a_stretched_indicator_keeps_both_edges() {
        let mid = Indicator::at(0).slide(1, 0.2);
        assert!(mid.right - mid.left > 1.);
        assert_eq!(mid.slide(0, 0.), mid);
        assert_eq!(mid.slide(0, 1.), Indicator::at(0));
    }

    #[test]
    fn check_waits_for_completion_and_snaps_with_reduced_motion() {
        let active = ProgressRing::new(0.999, 700., true);
        assert_eq!(active.percent, 99);
        assert_eq!(active.check, [0., 0.]);
        assert_eq!(ProgressRing::new(1., 0., true).check, [1., 1.]);
        assert_eq!(ProgressRing::new(1., 0., false).check, [0., 0.]);
        assert_eq!(ProgressRing::new(1., 600., false).check, [1., 1.]);
    }
}

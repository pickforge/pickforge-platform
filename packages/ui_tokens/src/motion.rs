//! Motion curve (`ease-forge`), reversible mid-flight transitions, and 8 fps marble stepping.

/// Canonical `ease-forge` cubic-bezier(0.28, 0.76, 0.24, 1.0) evaluated at `t` in `[0, 1]`.
pub fn ease_forge(t: f32) -> f32 {
    if t <= 0.0 {
        return 0.0;
    }
    if t >= 1.0 {
        return 1.0;
    }
    // Solve B_x(u) = t using Newton-Raphson with fallback bisection.
    let mut u = t;
    for _ in 0..6 {
        let x = cubic_bezier(u, 0.28, 0.24) - t;
        let dx = cubic_bezier_deriv(u, 0.28, 0.24);
        if x.abs() < 1e-5 || dx.abs() < 1e-6 {
            break;
        }
        u = (u - x / dx).clamp(0.0, 1.0);
    }
    cubic_bezier(u, 0.76, 1.0).clamp(0.0, 1.0)
}

fn cubic_bezier(u: f32, p1: f32, p2: f32) -> f32 {
    let inv = 1.0 - u;
    3.0 * inv * inv * u * p1 + 3.0 * inv * u * u * p2 + u * u * u
}

fn cubic_bezier_deriv(u: f32, p1: f32, p2: f32) -> f32 {
    let inv = 1.0 - u;
    3.0 * inv * inv * p1 + 6.0 * inv * u * (p2 - p1) + 3.0 * u * u * (1.0 - p2)
}

/// Reversible transition that interpolates between the current visible value and target
/// using `ease_forge` on elapsed time, continuing smoothly from the visible value on interruption
/// and snapping immediately when reduced motion is active.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Transition {
    start: f32,
    current: f32,
    target: f32,
    elapsed_ms: f32,
    duration_ms: f32,
}

impl Transition {
    pub fn new(initial: f32, duration_ms: f32) -> Self {
        let clamped = initial.clamp(0.0, 1.0);
        Self {
            start: clamped,
            current: clamped,
            target: clamped,
            elapsed_ms: duration_ms.max(1.0),
            duration_ms: duration_ms.max(1.0),
        }
    }

    pub fn set_target(&mut self, target: f32, reduced_motion: bool) {
        let clamped = target.clamp(0.0, 1.0);
        if (clamped - self.target).abs() <= f32::EPSILON && !reduced_motion {
            return;
        }
        self.target = clamped;
        if reduced_motion {
            self.start = clamped;
            self.current = clamped;
            self.elapsed_ms = self.duration_ms;
        } else {
            self.start = self.current;
            self.elapsed_ms = 0.0;
        }
    }

    pub fn advance(&mut self, dt_ms: f32, reduced_motion: bool) -> bool {
        if reduced_motion {
            let changed = (self.current - self.target).abs() > f32::EPSILON;
            self.start = self.target;
            self.current = self.target;
            self.elapsed_ms = self.duration_ms;
            return changed;
        }
        if self.is_settled() {
            return false;
        }
        self.elapsed_ms = (self.elapsed_ms + dt_ms.max(0.0)).min(self.duration_ms);
        let t = (self.elapsed_ms / self.duration_ms).clamp(0.0, 1.0);
        self.current = self.start + (self.target - self.start) * ease_forge(t);
        if t >= 1.0 {
            self.current = self.target;
        }
        true
    }

    pub fn value(&self) -> f32 {
        self.current
    }

    pub fn is_settled(&self) -> bool {
        (self.current - self.target).abs() <= f32::EPSILON && self.elapsed_ms >= self.duration_ms
    }
}

/// Canonical Bayer 4x4 normalized threshold matrix (`(v + 0.5) / 16.0`).
pub const BAYER_4X4: [f32; 16] = [
    0.5 / 16.0,
    8.5 / 16.0,
    2.5 / 16.0,
    10.5 / 16.0,
    12.5 / 16.0,
    4.5 / 16.0,
    14.5 / 16.0,
    6.5 / 16.0,
    3.5 / 16.0,
    11.5 / 16.0,
    1.5 / 16.0,
    9.5 / 16.0,
    15.5 / 16.0,
    7.5 / 16.0,
    13.5 / 16.0,
    5.5 / 16.0,
];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BustState {
    Idle,
    Thinking,
    Writing,
    NeedsYou,
    Error,
    Sleeping,
}

impl BustState {
    pub const fn label(self) -> &'static str {
        match self {
            Self::Idle => "idle",
            Self::Thinking => "thinking",
            Self::Writing => "writing",
            Self::NeedsYou => "needs you",
            Self::Error => "error",
            Self::Sleeping => "sleeping",
        }
    }

    pub const fn static_ember_glow(self) -> f32 {
        match self {
            Self::NeedsYou => 0.8,
            Self::Thinking => 0.42,
            Self::Writing => 0.55,
            Self::Idle | Self::Error | Self::Sleeping => 0.0,
        }
    }

    pub const fn static_azimuth_deg(self) -> f32 {
        match self {
            Self::NeedsYou => 250.0,
            _ => 225.0,
        }
    }
}

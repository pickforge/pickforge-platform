//! Brontes native viewer control-request and takeover state machine (#139).
//!
//! Enforces every approved interaction rule:
//! - Thumbnail keeps the live session undimmed with compact request + "Take control" at bottom.
//! - Expanded viewer dims only the session and emphasizes request, portrait, and action with session ID visible.
//! - Expand/collapse preserves pending request without taking control.
//! - Taking control opens with the request visible above controls by default; collapsible and reopenable in place
//!   while keeping session ID, timer, and "Return control" fixed.
//! - Hand-back or expiry clears the request so each new takeover starts fresh.

use crate::motion::Transition;
use crate::tokens::DurationsMs;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ViewerSize {
    Thumbnail,
    Expanded,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ControlPhase {
    Watching,
    RequestPending {
        reason: String,
    },
    HumanControl {
        reason: Option<String>,
        request_open: bool,
        remaining_secs: u32,
    },
}

#[derive(Clone, Debug, PartialEq)]
pub struct TakeoverViewState {
    pub session_id: String,
    pub size: ViewerSize,
    pub phase: ControlPhase,
    dim_transition: Transition,
    request_panel_transition: Transition,
}

impl TakeoverViewState {
    pub fn new(session_id: impl Into<String>, size: ViewerSize) -> Self {
        Self {
            session_id: session_id.into(),
            size,
            phase: ControlPhase::Watching,
            dim_transition: Transition::new(0.0, DurationsMs::STATE),
            request_panel_transition: Transition::new(0.0, DurationsMs::PANEL),
        }
    }

    pub fn request_control(&mut self, reason: impl Into<String>, reduced_motion: bool) {
        self.phase = ControlPhase::RequestPending {
            reason: reason.into(),
        };
        self.sync_targets(reduced_motion);
    }

    /// Expanding or collapsing preserves any pending request without taking control.
    pub fn set_size(&mut self, size: ViewerSize, reduced_motion: bool) {
        self.size = size;
        self.sync_targets(reduced_motion);
    }

    pub fn take_control(&mut self, lease_secs: u32, reduced_motion: bool) {
        let reason = match &self.phase {
            ControlPhase::RequestPending { reason } => Some(reason.clone()),
            ControlPhase::HumanControl { reason, .. } => reason.clone(),
            ControlPhase::Watching => None,
        };
        let has_reason = reason.is_some();
        self.phase = ControlPhase::HumanControl {
            reason,
            request_open: has_reason,
            remaining_secs: lease_secs,
        };
        self.sync_targets(reduced_motion);
    }

    pub fn toggle_request_panel(&mut self, reduced_motion: bool) -> bool {
        if let ControlPhase::HumanControl {
            reason: Some(_),
            request_open,
            ..
        } = &mut self.phase
        {
            *request_open = !*request_open;
            let open = *request_open;
            self.sync_targets(reduced_motion);
            return open;
        }
        false
    }

    pub fn tick_lease(&mut self, elapsed_secs: u32, reduced_motion: bool) {
        if let ControlPhase::HumanControl { remaining_secs, .. } = &mut self.phase {
            *remaining_secs = remaining_secs.saturating_sub(elapsed_secs);
            if *remaining_secs == 0 {
                self.hand_back(reduced_motion);
            }
        }
    }

    pub fn hand_back(&mut self, reduced_motion: bool) {
        self.phase = ControlPhase::Watching;
        self.sync_targets(reduced_motion);
    }

    pub fn advance(&mut self, dt_ms: f32, reduced_motion: bool) -> bool {
        let a = self.dim_transition.advance(dt_ms, reduced_motion);
        let b = self.request_panel_transition.advance(dt_ms, reduced_motion);
        a || b
    }

    /// Session dim opacity (0.0 in thumbnail and human control; up to 0.84 when expanded with pending request).
    pub fn session_dim_alpha(&self) -> f32 {
        self.dim_transition.value() * 0.84
    }

    /// Session scale (1.0 normally; 0.96 when expanded takeover is active).
    pub fn session_scale(&self) -> f32 {
        1.0 - self.dim_transition.value() * 0.04
    }

    /// Animated visibility [0.0..1.0] of the collapsible request card during human control.
    pub fn request_card_factor(&self) -> f32 {
        self.request_panel_transition.value()
    }

    pub fn primary_action_label(&self) -> &'static str {
        match self.phase {
            ControlPhase::HumanControl { .. } => "Return control",
            ControlPhase::RequestPending { .. } | ControlPhase::Watching => "Take control",
        }
    }

    fn sync_targets(&mut self, reduced_motion: bool) {
        let should_dim = self.size == ViewerSize::Expanded
            && matches!(self.phase, ControlPhase::RequestPending { .. });
        self.dim_transition
            .set_target(if should_dim { 1.0 } else { 0.0 }, reduced_motion);

        let show_request_card = matches!(
            self.phase,
            ControlPhase::HumanControl {
                reason: Some(_),
                request_open: true,
                ..
            }
        );
        self.request_panel_transition
            .set_target(if show_request_card { 1.0 } else { 0.0 }, reduced_motion);
    }
}

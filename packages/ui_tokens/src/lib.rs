pub mod motion;
pub mod takeover;
pub mod tokens;
pub mod voice;

pub use motion::{BAYER_4X4, BustState, Transition, ease_forge};
pub use takeover::{ControlPhase, TakeoverViewState, ViewerSize};
pub use tokens::{Colors, DurationsMs, Radii, Rgb, Spacing, TOKENS_VERSION};
pub use voice::{
    VOICE_BAR_COUNT, VOICE_HEIGHT_PX, VOICE_LIVE_MIN_WIDTH_PX, VOICE_MAX_WIDTH_PX,
    VOICE_MIN_WIDTH_PX, VoicePhase, VoiceVisualState, trim_single_line_tail,
};

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tokens_match_pinned_v3_2_json() {
        let json = include_str!("../tokens/design-tokens.v3.json");
        assert!(json.contains(&format!("\"version\": \"{TOKENS_VERSION}\"")));
        assert!(json.contains("#0A0A0B"));
        assert!(json.contains("#0F0F11"));
        assert!(json.contains("#17171A"));
        assert!(json.contains("#8B8B93"));
        assert!(json.contains("#E9E6DF"));
        assert!(json.contains("#FF7A1A"));
        assert_eq!(Colors::GROUND.as_u32(), 0x0A0A0B);
        assert_eq!(Colors::SURFACE_2.as_u32(), 0x17171A);
        assert_eq!(Colors::MUTED.as_u32(), 0x8B8B93);
        assert_eq!(Colors::EMBER.as_u32(), 0xFF7A1A);
    }

    #[test]
    fn ease_forge_and_reversible_transitions_behave_smoothly() {
        assert_eq!(ease_forge(0.0), 0.0);
        assert_eq!(ease_forge(1.0), 1.0);
        assert!(ease_forge(0.25) > 0.65);

        let mut tr = Transition::new(0.0, DurationsMs::PANEL);
        tr.set_target(1.0, false);
        tr.advance(170.0, false);
        let mid_open = tr.value();
        assert!(mid_open > 0.8);
        // Reverse mid-flight preserves visible value at reversal instant and eases toward 0
        tr.set_target(0.0, false);
        assert_eq!(tr.value(), mid_open);
        tr.advance(170.0, false);
        assert!(
            tr.value() < 0.25,
            "closing halfway should ease out below 0.25, got {}",
            tr.value()
        );

        // Intermediate target settles accurately (no curve distortion on resting value)
        tr.set_target(0.25, true);
        assert!((tr.value() - 0.25).abs() < 1e-5);
        assert!(tr.is_settled());
    }

    #[test]
    fn brontes_takeover_preserves_request_across_resize_and_collapse() {
        let mut st = TakeoverViewState::new("desk-1a2b3c", ViewerSize::Thumbnail);
        st.request_control("Confirm two-factor prompt", false);
        st.advance(400.0, false);
        assert_eq!(st.session_dim_alpha(), 0.0);
        assert_eq!(st.primary_action_label(), "Take control");

        // Expanding keeps pending request without taking control and dims session
        st.set_size(ViewerSize::Expanded, false);
        st.advance(400.0, false);
        assert!(matches!(st.phase, ControlPhase::RequestPending { .. }));
        assert!(st.session_dim_alpha() > 0.8);

        // Taking control clears dim and shows request above controls by default
        st.take_control(300, false);
        st.advance(400.0, false);
        assert_eq!(st.session_dim_alpha(), 0.0);
        assert_eq!(st.primary_action_label(), "Return control");
        assert_eq!(st.request_card_factor(), 1.0);

        // Collapsing and reopening preserves control, timer, and reverses mid-flight
        assert!(!st.toggle_request_panel(false));
        st.advance(170.0, false);
        assert!(st.request_card_factor() > 0.0 && st.request_card_factor() < 1.0);
        assert!(st.toggle_request_panel(true));
        assert_eq!(st.request_card_factor(), 1.0);

        // Expiry clears request cleanly
        st.tick_lease(300, true);
        assert_eq!(st.phase, ControlPhase::Watching);
        assert_eq!(st.request_card_factor(), 0.0);
    }

    #[test]
    fn voice_visual_and_single_line_tail_trim_from_left() {
        let mut voice = VoiceVisualState::default();
        voice.set_phase(VoicePhase::Listening { raw: false }, false);
        voice.set_text_width(48, false);
        voice.step(0.8, 120.0, false);
        assert!(voice.width_px() > VOICE_MIN_WIDTH_PX);
        assert_eq!(voice.phase.accent_color(), Colors::EMBER);
        assert_eq!(voice.phase.accessible_label(), "Listening");

        voice.set_phase(VoicePhase::Listening { raw: true }, true);
        voice.step(0.6, 50.0, true);
        assert_eq!(voice.phase.accent_color(), Colors::MARBLE);
        assert_eq!(voice.phase.accessible_label(), "Raw dictation");

        let long = "Let us test the new version on Friday before shipping the release";
        let trimmed = trim_single_line_tail(long, 28);
        assert!(trimmed.starts_with("… "));
        assert!(trimmed.ends_with("release"));
        assert!(trimmed.chars().count() <= 28);

        // Exact reduced-motion width target and single-line newline normalization
        voice.set_text_width(1, true);
        assert!((voice.width_px() - VOICE_LIVE_MIN_WIDTH_PX).abs() < 0.01);
        assert_eq!(trim_single_line_tail("hello\nworld", 30), "hello world");
        assert_eq!(trim_single_line_tail("hello world", 1), "…");
        assert!(trim_single_line_tail("hello world", 1).chars().count() <= 1);
    }
}

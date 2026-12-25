# Motion and Interaction (v3)

One rule: **the interface glides, the marble steps.**

## 1. Interface motion (glides)

All operational app UI transitions use one calm easing curve (the editorial site `pickforge.dev` keeps `cubic-bezier(0.16, 1, 0.3, 1)` with `140 / 220 / 340ms` via `[data-surface="editorial"]`):

```css
--ease-forge: cubic-bezier(0.28, 0.76, 0.24, 1);
```

### Durations

| Action | Duration | Token | Notes |
| --- | --- | --- | --- |
| Button / control press | `190ms` (`140ms` editorial) | `--duration-press` (`--dur-press`) | Pill scales to `0.94`; circle send presses to `0.82` and springs back |
| Menu, sheet or notice on the way out | `140ms` | `--duration-exit` | `--ease-exit`, `cubic-bezier(0.4, 0, 1, 1)`. Leaving is faster than arriving |
| Color, pill, and state change | `360ms` (`220ms` editorial) | `--duration-state` (`--dur-state`) | `--ease-forge` |
| Bubble, panel, active row, selector glide | `560ms` (`340ms` editorial) | `--duration-panel` (`--dur-glide`) | New bubble grows from its tail corner; panels rise `16px -> 0`; selector indicator glides |
| Panel in the compact desktop density | `220ms` | `--duration-compact` | `--ease-forge` |
| Image unfold / click pulse | `460ms` | `--duration-media` | `--ease-forge` |
| Section scroll reveal (web entrances only) | `720ms` | `--duration-reveal` (`--dur-reveal`) | `translateY(22px) -> 0`, blur `6px -> 0`, `90ms` stagger; never for routine app state |
| Studio portrait entrance (web entrances only) | `820ms` | `--duration-hero` (`--dur-hero`) | Three-portrait home entrance (`85-90ms` stagger); never for routine app state |
| Copy confirmation window | `1400ms` | `--duration-copy-feedback` | Single-ember copy confirmation before reverting to marble |

Press is `190ms` in every app. Only the editorial site uses `140ms`. Do not type another value.
In Flutter, read `state` and `panel` from `ForgeTheme.of(context)`. A theme pack may change them, and the `ForgeMotion` constants hold the default pack only.

### Restraint rules

- Nothing bounces more than once.
- Nothing loops except the text caret, the open-ended ring while work runs, the approval fuse line, visible busts, and visible large or active Lasca marks.
- Animate `transform` and `opacity` only. Stop offscreen loops (`IntersectionObserver` or visibility checks).
- A single orange focus indicates activity or attention; never light two competing embers.
- Reverse transitions cleanly from the current visible state when interrupted mid-flight (such as closing a panel or collapsing a row before it settles).

### Fila component motion (v3.4.0)

| Component | Motion | Duration | Reduced motion |
| --- | --- | --- | --- |
| Marble selector | Marble pill slides under the selected segment | `360ms` (`--duration-state`) | Pill jumps to the selected segment |
| Marble toggle | Thumb slides between off and on, track color changes with it | `190ms` (`--duration-press`) | Thumb and track swap at once |
| Expandable row | Body opens below the header, size and fade together. The header stays fixed. Chevron turns `90` degrees | `560ms` (`--duration-panel`) | Body and chevron swap at once |
| Decision stage entry | Fade in with an `8dp` rise | `360ms` (`--duration-state`) | Stage appears at once |
| Step track | Segment color change | `360ms` (`--duration-state`) | Color swaps at once |

Interrupting any of these reverses from the current visible value. Do not restart from the end state.

## 2. Bust motion ("Misto")

A bust combines smooth body physics with stepped 1-bit drawing:

- **Body (smooth):** The canvas breathes, leans, nods, and shakes through a CSS or GPU transform smoothed with a `~110ms` time constant (`k = 1 - exp(-dt * 9)`).
- **Bitmap (stepped):** The 1-bit Bayer 4x4 dither redraws at **8 frames per second** (`125ms` per step) in every state. Pose swaps are hard cuts.
- **Entrance (web):** When a bust scrolls into view, its visibility ramps in discrete steps (`+0.2` per `8 fps` frame) so the marble appears dot by dot.
- **State channels:** States communicate through three channels only: **pose**, **white light**, and **ember**. Never add glitch bars, scanlines, noise shakes, or decorative rays.

| State | Pose | White light | Ember (forge light) | Body transform |
| --- | --- | --- | --- | --- |
| `idle` | `base` | Drifts slowly (`225° ± 22°`) | None (`0`) | Gentle breathing (`±1u` Y) |
| `thinking` | `thinking` (eyes down) | Sweeps wide (`225° ± 55°`) | Thin rim, slow pulse (`0.42 ± 0.10`) | Leans `-2.5°`, `+2u` Y |
| `writing` | Alternates `base` and `speaking` in speech rhythm | Steady (`225° ± 10°`) | Thin rim (`0.55`) | Small vertical bob, scale `1.01` |
| `needs-you` | `waiting` (looks at viewer) | Fixed (`250°`) | Full forge light, pulses (`0.82 ± 0.18`) | Rises `-2u` Y, scale `1.04` |
| `error` | `thinking` (eyes down) | Dimmed to `60%` | None (`0`) | Single damped horizontal "no" shake, then still |
| `sleeping` | `sleeping` (eyes closed) | Dim, slow breath (`0.62 ± 0.06`) | None (`0`) | Tilts `+4°`, `+5u` Y, scale `0.98`, slower breath |

### Living marble relief motion (`relief`, v3.4.2)

Operational app lists and headers using `relief` mode keep resting rows completely still (**0 fps**, zero redraws on scroll) and animate only visible active busts through GPU layers over a cached shaded relief image:

| Phase | Pose | Light & orbit | Body & gaze | Loop cost |
| --- | --- | --- | --- | --- |
| `idle` / `sleeping` | `base` / `sleeping` | Calm gallery key light (`E = 0`, no orbit) | Static posture and gaze | **0 fps** (cached image) |
| Activation / `needs-you` | `waiting` | Normal-mapped forge bounce wakes on right cheek/jaw | Anticipation dip, eager lift and tilt toward badge, bright eye catchlight shift | One-shot settle + gentle alert hold |
| `thinking` / `writing` | `thinking` / `speaking` | Grazing forge bounce + depth-sorted sweeping ember orbital ribbon | Focused lean and rhythm, narrowed focused gaze | Active visible bust only (GPU canvas) |
| Completion (active -> `idle`) | `base` | Warm brow bloom + single expanding fading marble ring | Compression-pop, proud lift, brief relieved blink, then lock still | One-shot (~900ms), then **0 fps** |
| `error` | `thinking` | Dimmed key light (`60%`, `E = 0`) | Single damped horizontal shake, then still | One-shot (~900ms), then **0 fps** |

Offscreen busts pause automatically via viewport visibility checks. Under `prefers-reduced-motion: reduce`, states swap cleanly without spring travel, gaze motion, or orbital animation, keeping pose, forge bounce, and a static ember arc segment while working.

## 3. Lasca and icon motion

- **At `64 px` and above (web, apps, splash screens):** Bayer 4x4 dithered bitmap stepping at **8 fps**, with the white light drifting `225° ± 14°` and the forge glow pulsing on the chip side.
- **Below `64 px` (nav, favicon, tray, OS icons):** solid geometry.
- **Where animation is used:**
  - Site and in-app surfaces: always animated at `64 px+`.
  - Browser tab favicon: animate only during an active event (such as an install finishing); keep static otherwise.
  - System tray: animate while work is active (for example, dictation recording); keep static when idle.
  - Android splash screen: animated vector or icon where supported.
  - Home screen, dock, and desktop launchers: static solid export.

## 4. Reduced motion (`prefers-reduced-motion: reduce`)

Required across web and apps:

- **Interface:** disable transitions, scroll reveals, and spring presses.
- **Busts:** keep the current pose and static ember level (`az = 225°`, `glow = 0.8`), and stop body transforms, light drift, and `8 fps` stepping.
- **Lasca:** render one static frame (`az = 225°`, `glow = 0.8`) and stop `requestAnimationFrame`.

## Panteão only

Brasa editorial uses the Forge curve with 280 ms for state changes and 300 ms for panels.
The owner chose these times on 2026-12-25, after a side by side video against the default 360 and 560 ms. Every Panteão screen uses them.
A guard against accidental taps keeps its own time. Do not shorten it with the animation.
The full decision stage keeps the 8 dp rise and fade. Its fuse tracks the supplied fraction directly.
Under reduced motion, show the final state immediately. Keep the deadline and actions visible.
Underline tabs retain their shared timing.

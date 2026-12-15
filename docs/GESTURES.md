# Gesture library

All 32 gestures as built, for review on a real device. The source is Appendix A of the v1 build spec. Changes made since then are folded in: fade mode (v2.1 to v2.3), and the device-testing fixes from 2026-12-15.

Use the **Your notes** column to write down what happens on the phone: works, works sometimes, stops working after a while, can't see it under your finger.

| ID | Gesture | How to do it | What should happen | Your notes |
|---|---|---|---|---|
| G1 | Tap | One finger down and up in under 250 ms, moving less than 10 pt | Ripple ring from the touch point with a bright core dot. Ring expands to about 120 pt, ease-out, about 0.6 s. | |
| G2 | Double tap | Two taps under 300 ms apart and under 30 pt apart | A second, larger ring chases the first, plus a brief flash at the center. Rings reach about 250 pt; the second starts about 80 ms after the first. | |
| G3 | Triple tap | Three taps, each under 300 ms after the last | Particle burst (about 24 particles) outward, with a ring. Particles fly out with drag and fade. | |
| G4 | Rhythm taps | 4 or more taps at a steady tempo (within 20%) | Ring pulses at the last tap point, repeating at the tapped tempo. Keeps pulsing about 8 s, each pulse slightly dimmer; tapping elsewhere moves it. | |
| G5 | Long press | One finger held still for over 400 ms. The orb grows to about 150 pt across in its first moments so it shows around a fingertip. | Glow pools under the finger and grows into a soft orb. Orb grows and slowly breathes; faint particles drift inward. | |
| G6 | Hold and release | Lift the finger after a G5 hold | Orb releases as a shockwave ring. Expands fast then slows; strength scales with hold time (capped around 2 s). | |
| G7 | Draw | One finger moves more than 10 pt | Ink line with a soft glow, tapered ends and a brighter sparkle at the stroke head. Line thins as speed rises; the head sparkle trails slightly behind the finger. | |
| G8 | Flick | Fast stroke where the finger lifts while still moving | Stroke detaches and keeps flying as a comet. Carries momentum, slows with drag, bounces softly off screen edges, then fades. | |
| G9 | Scribble | 3 or more direction reversals within about 1 s over a small area | Ink under the scribble dissolves into particles (works as an eraser). Particles drift upward and fade as the scribble passes over them. | |
| G10 | Circle | Stroke closes into a near-circular loop | Loop snaps into a clean ring and sends out 3 concentric echo rings; the ring stays as ink. Echoes expand and fade about 150 ms apart. | |
| G11 | Spiral | Stroke winds 1.5 or more turns, inward or outward | Inward: nearby ink and particles are pulled into a vortex that ends in a flash. Outward: a swirl bursts away from the center. Inward accelerates toward the center; outward decelerates. | |
| G12 | Zigzag | 3 or more sharp direction changes within one stroke | Stroke turns into a jagged electric arc with small branching sparks. Arc flickers and crackles for about 1 s. | |
| G13 | Double-tap drag (slingshot) | Tap, then touch down again quickly and drag | Anchor at the first tap with an elastic line to the finger. Line stretches and glows; on release it snaps back and launches particles toward the anchor. | |
| G14 | Hold-drag (magnet) | Hold over 400 ms, then drag | The glowing orb follows the finger and pulls nearby particles along; nearby ink is tugged. Orb leaves a light trail; pulled items lag with spring physics; tugged ink springs back to rest on release. | |
| G15 | Dwell | Pause over 300 ms mid-stroke without lifting | Ink blooms at that point like a blot soaking into paper. Blot grows while you dwell, with soft feathered edges. | |
| G16 | Two-finger tap | Two fingers down and up together in under 250 ms | Two ripples linked by a glowing filament that pulses once. Filament brightens as the rings expand. | |
| G17 | Two-finger drag | Two fingers move together in the same direction | A ribbon fills the space between the fingers, with a gradient edge. Ribbon width follows the finger gap and stretches or twists as it changes. | |
| G18 | Pinch in | Two fingers move toward each other | Nearby ink and particles are pulled toward the pinch center, with a flash when the pinch finishes. Compression speeds up as the fingers close; the finish is a quick implosion. | |
| G19 | Pinch out | Two fingers move apart | Shockwave expands from the center; nearby ink ripples like water. Ink wobbles outward, then springs back to rest. | |
| G20 | Two-finger rotate | Two fingers rotate around their midpoint | Swirl field around the midpoint; particles orbit and ink twists slightly. Keeps spinning with momentum after release, then slows to a stop. | |
| G21 | Orbit | One finger held still while a second finger circles it | Held finger glows as a core; the orbiting finger leaves a circular trail that becomes a ring. Particles keep orbiting the core for a few seconds after release. | |
| G22 | Three-finger tap or swipe | Tap: three fingers down and up together. Swipe: three fingers move together | Tap: three linked ripples form a triangle. Swipe: a wave sweeps across the screen in the swipe direction. Wave nudges ink slightly as it passes and fades at the far edge. | |
| G23 | Four or five-finger tap (palm splash) | 4 or 5 fingers down and up together | Large splash from the center point of the fingers, with a brief full-canvas flash. Big radial burst (more particles than G3) and a subtle screen pulse. | |
| G24 | Five-finger gather and spread | Gather: five fingers move together. Spread: five fingers move apart | Gather: all ink on screen is sucked into one glowing orb at the center. Spread: the orb explodes outward and the ink is restored. Gather accelerates inward; spread is a full-screen nova that returns ink to where it was. | |
| G25 | Finger drumming | 4 or more taps in about 1 s, alternating between 2 or more fingers at different spots | Ripples hop between the touch points, linked by thin lightning-like lines. Each hop gets brighter as the tempo rises. | |
| G26 | Rake | 3 or more fingers drag in the same direction | One ink line per finger, with a faint shimmer between the lines. Lines keep the finger spacing; the shimmer travels with the stroke heads. | |
| G27 | Touch a stroke | Tap on existing ink | The stroke rings like a plucked string; a glow travels both ways from the touch point. Wave decays along the stroke; the stroke wobbles, then returns to rest. | |
| G28 | Cross a stroke | A new stroke crosses existing ink | Spark burst at the crossing; the older stroke ripples briefly. Sparks fly off along both stroke directions. | |
| G29 | Close a shape | A stroke that comes back to where it started (within about 36 pt), not circle-like. Overshooting past the start or crossing over it still counts. | Glow floods into the enclosed area from the closing point. Flood spreads fast, then settles to a faint pulse; the fill stays. | |
| G30 | Edge touch or swipe | Touch begins within about 20 pt of a screen edge | Edge glows like a bumper and a wave pushes in from that edge. Wave travels about a third of the screen; nearby ink ripples. | |
| G31 | Lift-off | Any finger lifts and no other gesture claims it | A soft halo blooms at the lift point and fades. Bloom size follows speed at lift; fast lifts leave a short trail. | |
| G32 | Idle | No touch for 5 or more seconds | Canvas breathes: faint drifting motes, ink shimmers softly, everything dims after about 30 s. Very slow motion, with the frame rate throttled to save battery. | |

## Fade mode (wind button)

- **Plain lines** fade away from start to end after you lift: about 0.5 s before the fade begins, then 2.2 s.
- **Shapes stay:** circles (G10), spirals (G11) and closed shapes (G29).
- **Erasing part of a shape** (G9 scribble) unravels the whole shape outward from where you touched it, over 1.8 s. Undo brings it back.

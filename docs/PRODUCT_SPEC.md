# Product specification

## Promise

POCKETROLL is a premium virtual camera: a tiny physical-style camera living inside the iPhone. Taking a photograph should feel tactile and memorable. It is a focused capture-and-keepsake experience, not a social feed, professional editing suite, filter marketplace, or AI camera gimmick.

The signature journey is:

1. Open the camera with the preview in focus and few controls.
2. Take a photo and feel mechanical shutter feedback.
3. See a print emerge from the camera housing, initially undeveloped.
4. Wait, hold, or optionally shake while the image develops organically.
5. Choose a film look, save/share, and find the photo in Rolls.

## Identity

**NEO-ANALOG INDUSTRIAL MINIMALISM** combines modern simplicity, cinematic restraint, industrial tactility and a slight retro-futuristic character. Use deep graphite, warm off-white prints, restrained typography, technical monospace details, minimal accent color, subtle physical depth and excellent spacing.

The preview is the primary visual element. Show camera name, stock, exposure/status, zoom, shutter, and small secondary controls when relevant. Quiet the interface when controls are unnecessary. Avoid dashboards, generic floating cards, pervasive pills, excessive gradients/glass, colorful childish styling and cyberpunk motifs. Establish original geometry, branding, assets, sounds and motion; do not copy Pico Cam or social-camera layouts.

Every animation must convey a physical purpose: mass, friction, resistance or momentum. Use safe areas and adaptive geometry. Never position an interaction on a hard-coded Dynamic Island location or make the hardware cutout a button.

## Camera and films

**POCKET 01** is the first camera, a small premium physical instrument. Its free experience must remain useful without purchases. A camera-definition model may later describe distinct cameras without duplicating the capture infrastructure.

| Stock | Intent | Processing character |
| --- | --- | --- |
| P400 | Warm, natural, flattering skin | Subtle grain and soft highlights with restrained warmth |
| MILK | Creamy, gentle, pastel leaning | Lower contrast and soft highlight rolloff |
| MONO | Clean monochrome separation | Controlled deep blacks and film-like grain |

Films are image pipelines, not transparent color overlays. Preserve the immutable original. Each selected look produces a separate derivative. Normalize orientation, then use appropriate exposure, white balance, tone curve, color transform, highlight rolloff, grain, and optional restrained bloom/halation/vignette. Frames and timestamps belong to a later explicit option, not a destructive original edit.

## Development

Progress spans 0.0–1.0. Time alone always completes development; holding and shaking may accelerate it. Shaking must never be required. Revealing should alter fog, contrast, saturation, brightness, detail and grain visibility rather than only image opacity. Use low-resolution previews during interaction and full-resolution processing for final output.

## Rolls and export

Persist metadata in SwiftData and images on the filesystem. Keep originals, derivatives and thumbnails distinct. Rolls includes a grid, detail, favorite and user-initiated delete. Define deletion and recovery behavior explicitly before implementation. Support saving a derivative through Photos and sharing through the system share sheet. Handle permission refusal without losing the local capture.

## Accessibility and performance

Support VoiceOver labels and logical order, Dynamic Type, Reduce Motion, appropriate contrast, and approximately 44pt touch targets. Offer development without motion input. Adapt compact screens and hardware safe areas.

Protect startup and capture latency, scrolling, processing latency, memory and thermal behavior. Camera session control and expensive imaging stay off the UI thread. Reuse CIContext and bound caches. Measure on real devices before optimization claims or adding Metal.

## Scope boundaries

Use Swift, SwiftUI, AVFoundation, Core Image, Core Motion, Core Haptics, SwiftData, filesystem storage and Photos on iOS 18+. No third-party runtime dependencies initially. ActivityKit requires a justified Live Activity; no decorative Dynamic Island integration. StoreKit 2 follows a stable core, potentially supporting additional cameras, film packs, frames and camera drops. No monetization gate on the initial usable Pocket 01.

Windows is the authoring/control environment. Apple compilation and simulator execution occur on genuine macOS; hardware acceptance occurs on a physical iPhone. TestFlight and App Store readiness require account access, signing, real archives, privacy review, assets and manual QA. The phased plan controls implementation order.

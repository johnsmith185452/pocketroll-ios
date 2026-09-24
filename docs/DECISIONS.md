# Engineering decisions

## D001 — Windows authoring, macOS validation

Accepted 2026-09-21. Use the user's Windows computer for source control and code, and GitHub-hosted macOS for Xcode builds/tests. No local Windows Swift installation is needed. Simulator compilation initially needs no signing identity or Apple Developer membership. Real iPhone distribution is a separate gate.

## D002 — Declarative project

Use [XcodeGen](https://github.com/yonaskolb/XcodeGen) and `project.yml`; generate the Xcode project in CI and ignore it in Git. XcodeGen is a development tool explicitly requested by the owner, not a runtime dependency. Homebrew on the macOS runner supplies it when absent, and the workflow records its version. Revisit exact version pinning if generator drift produces instability.

## D003 — Native baseline

Use Swift 6 with strict concurrency, SwiftUI, and iOS 18 minimum. Ship no third-party runtime frameworks. Hardware/services stay outside views; introduce abstractions only for ownership, reuse or meaningful tests. Core Image precedes any Metal work. SwiftData stores metadata and the filesystem stores image assets.

## D004 — CI environment and trust

Use `macos-latest`, a maintained moving runner, and its default Xcode. Print OS/Xcode/Swift versions and discover an actually available iPhone simulator running iOS 18+. Fail with diagnostics if none exists. Pin checkout and artifact actions to verified release commit hashes; grant only `contents: read` and avoid retaining checkout credentials. Cancel superseded runs on the same ref and retain artifacts for seven days to limit waste.

Sources: [runner images](https://github.com/actions/runner-images), [checkout](https://github.com/actions/checkout/releases/tag/v7.0.1), [artifact upload](https://github.com/actions/upload-artifact/releases/tag/v7.0.1), [project specification](https://github.com/yonaskolb/XcodeGen/blob/master/Docs/ProjectSpec.md). Release refs verified on 2026-09-21. These are operational choices, not guarantees that a future runner never changes.

## D005 — Provisional application identity

Use `com.endriartono.pocketroll`, version 0.1.0, build 1 for unsigned development. Registration/availability of the bundle identifier is unverified and must be resolved in the owner's Apple Developer account before signed distribution. Target iPhone portrait first; captured image orientation handling remains a separate feature. Landscape UI and iPad support are outside the initial scope.

## D006 — Privacy-first foundation

The Phase 0 app has no network SDK, analytics, advertising, purchases or access to camera/Photos. Its privacy manifest declares no tracking, collected data or required-reason APIs. Reassess declarations when preferences/storage/framework usage changes; an empty initial manifest is not a completed release privacy review. Request permissions only when their features exist.

## D007 — Safe local location and repository

Create the project in `C:\Users\endri\Projects\pocketroll-ios`, outside OneDrive synchronization. Preserve the original empty Codex workspace. GitHub remote is `johnsmith185452/pocketroll-ios`, verified private at creation. GitHub CLI credentials live in the Windows credential store. Git commits use the user's existing Git identity.

## D008 — Camera ownership and baseline scope

One actor owns AVFoundation session/device configuration, capture and lifecycle operations off the UI actor. A small immutable preview bridge is explicitly unchecked Sendable because the main-actor preview layer must attach to the same session; it does not expose configuration methods. Per-photo delegates protect result/continuation state with a lock and stay retained until capture completion. The UI controller is main-actor isolated and uses explicit mutually exclusive stages.

Start with the rear wide-angle camera, bounded digital zoom up to the hardware limit or 3×, supported flash modes and tap focus. No microphone, video, lens-switching, or shutter-sound suppression is needed. Use iOS-17 rotation coordinator APIs (within the iOS-18 baseline) for preview/capture orientation, and check supported rotation angles. Review against [Apple's camera architecture](https://developer.apple.com/documentation/avfoundation/avcam-building-a-camera-app) and [capture delegate contract](https://developer.apple.com/documentation/avfoundation/avcapturephotocapturedelegate); the current full Apple sample itself targets a newer OS and is not imported.

## D009 — Preserve originals before Rolls

Original storage starts in Phase 2 so early captures are not disposable. Write original JPEG bytes to a unique temporary file, then rename to a never-overwritten `Captures/<UUID>/original.jpg`. Capture identity/timestamp remain attached. A storage failure retains the bytes in the controller and offers retry without recapture. Rolls metadata/recovery indexing arrives in Phase 7; early originals remain on disk meanwhile. Preview decoding uses ImageIO downsampling off the main actor, bounded to 1400 pixels. No film processing or destructive normalization touches original bytes.

## D010 — Capture identity and mechanical feedback

Assign a UUID/timestamp at the shutter request, validate every state transition, and preserve that identity through capture, storage failure/retry and reveal. Hardware shutter events carry the UUID; feedback is accepted once for the active capture. Invalid transitions are rejected and logged using static stage labels, without capture data or file paths.

Core Haptics uses a restrained strike/return-stop pattern and a system impact fallback, with engine start/reset/stop handling. A brief dark shutter pulse is disabled under Reduce Motion. The original sound asset is generated by `scripts/make_shutter_sound.py` with only Python's standard library; it is not copied from another camera. Custom audio defaults off until physical tuning and later Settings, while the system camera sound remains intact. If enabled, use Apple's [ambient audio category](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/ambient), which mixes with other audio and respects the Silent switch. No microphone/background-audio capability is added. Consult [Core Haptics lifecycle documentation](https://developer.apple.com/documentation/corehaptics/chhapticengine) when changing engine ownership.

## D011 — Photo ejection and honest simulator fixtures

Only eject after original storage succeeds. The state machine accepts completion for the same saved photo; a cancelled view task cannot complete another capture. Derive paper size and travel from available viewfinder geometry. Use a damped spring and a foreground housing lip; Reduce Motion places the print immediately. The paper initially suppresses contrast, saturation and detail while increasing fog and brightness. Phase 5 extends this initial stage into interactive development.

Debug simulator UI tests may explicitly opt into an original generated color target via `--ui-test-camera`. Show a visible simulator-test label, use isolated cache storage, and compile the fixture out of device and Release builds. These tests exercise app flow, persistence and layout, never claim hardware capture validation.

## D012 — Accessible development and motion lifecycle

After ejection, enter a dedicated developing state tied to the saved photo. A pure progress value clamps to 0–1 and rejects invalid elapsed time. Twelve active seconds complete a resting print; holding accelerates elapsed development and a normal/accessibility button activation adds a small boost. This remains usable with no motion hardware or disabled shaking.

One Core Motion service samples the latest fused user acceleration at 20 Hz while development is active. Hysteresis and a cooldown prevent one sustained acceleration from being counted repeatedly. Motion samples are neither stored nor sent anywhere. A visible toggle can stop motion sampling immediately. Follow Apple's [periodic sampling guidance](https://developer.apple.com/documentation/coremotion/cmmotionmanager); an explanatory motion usage string is included, while no pedometer, health data or recording APIs are used.

Use a monotonic clock and cancel the timer on inactivity/completion. Backgrounding clears held input and pauses progress; foregrounding resumes the same print without counting background time. Completion fires once. The UI progressively changes fog, saturation, contrast, brightness and blur on the downsampled preview; it does not repeatedly decode or render the full original. In-memory progress recovery across process termination is not yet persisted; immutable originals are retained and will be indexed by Rolls in Phase 7. Physical shake thresholds need device tuning before release.

## D013 — Versioned films and bounded rendering

Use an actor-owned Core Image engine and lazily create one reusable context away from UI initialization. P400, MILK and MONO have distinct exposure, saturation and tone curves. Restrained channel adjustment warms color stocks; neutral soft-light noise adds grain without coloring MONO. No bloom/halation or Metal is added without a demonstrated need. See Apple's [typed color filters](https://developer.apple.com/documentation/coreimage/color-adjustment-filters) and [context reuse guidance](https://developer.apple.com/library/archive/documentation/GraphicsImaging/Conceptual/CoreImaging/ci_performance/ci_performance.html).

ImageIO downsamples and normalizes preview orientation before processing. Cache at most six previews within 24 MiB, evict least recently used entries, and clear on memory warnings. Cancel obsolete selections and check cancellation before publishing results. Full resolution is rendered only on an explicit derivative request, to `derivatives/<stock>-v1.jpg` through a temporary file and atomic same-directory rename; original bytes are never rewritten. Use [orientation metadata normalization](https://developer.apple.com/documentation/coreimage/ciimageoption/applyorientationproperty) and [Core Image JPEG output](https://developer.apple.com/documentation/coreimage/cicontext/writejpegrepresentation(of:to:colorspace:options:)). Output is sRGB with image properties removed, including location; image tests verify this contract. Full-resolution export UI arrives in Phase 9. Changing a recipe requires a new version so existing cached outputs are not silently misidentified.

Film choice stays with the camera in memory between captures for now; Phase 7 adds per-photo persistence. After storage, the print uses a smaller adaptive area so film choices and actions fit on compact screens. Accessibility text may scroll naturally. Generated diagnostic fixtures demonstrate pipeline behavior; skin tones, highlight quality and device processing cost require real-photo/device review before release.

## D014 — Recoverable local Rolls

Accepted 2026-09-24. Preserve the existing Application Support/Captures directory. A SwiftData ModelActor owns local metadata and synchronous filesystem transactions; initialize its context from a detached task, pass immutable snapshots to the main-actor UI, and never move model objects across actors. Autosave and CloudKit are disabled. See Apple's [ModelActor ownership contract](https://developer.apple.com/documentation/swiftdata/modelactor).

Each original is preceded by an atomic capture journal containing identity, timestamp and initial film. Metadata save failure leaves the original durable and the camera offers retry. Identical capture retries are idempotent; different bytes or journal identity cannot replace an original. Startup indexes complete unindexed originals; pre-journal captures use their app-container file creation date. Corrupt journals are retained with a recovery notice, incomplete writes remain untouched, and missing originals retain visible metadata. No automatic database reset occurs.

Rolls contain 24 exposures. Persistent next-exposure counters survive deletion, so deleting an exposure never renumbers or reuses earlier slots. Selected film and favorite are per-photo metadata. Each user-confirmed delete moves the capture directory to app-owned trash, commits metadata deletion, then removes files. A crash before the metadata commit restores the directory; a crash after commit finishes cleanup. Failed staging preserves metadata. Failed commit rolls back and restores files; cleanup errors remain visible and retry at reopening.

Versioned 360px thumbnails live separately from originals and full-resolution derivatives. Rendering can yield, so thumbnail writes recheck metadata and original existence afterward to prevent recreating deleted files. Opening Rolls suspends the camera; returning synchronizes changes to the current print. Termination during development retains the saved capture as a developed Rolls entry; interactive progress itself is not persisted.

Declare FileTimestamp reason C617.1 for legacy recovery using metadata exclusively inside the app container, per Apple's [required-reason definitions](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons). This adds no network transmission or analytics. Physical low-space, backup/restore and device-lock behavior still require device QA.

## D015 — Premultiplied grain, recipe v2

Rolls thumbnail review exposed bright grain speckles that the original orientation/color tests did not bound. Run 35962452600 reproduced them with a uniform-midtone regression: every stock had a 107–109-level red-channel spread and reached 255 at both 128px and 360px. The test bypasses image caches and thumbnail encoding, isolating the film pipeline.

Apple documents [four independent random RGBA channels](https://developer.apple.com/library/archive/documentation/GraphicsImaging/Reference/CoreImageFilterReference/index.html#//apple_ref/doc/filter/ci/CIRandomGenerator) and requires [premultiplied input for color filters](https://developer.apple.com/documentation/coreimage/ciimage/premultiplyingalpha()). Premultiply generated noise before the color matrix so small random alpha does not amplify RGB beyond the intended amplitude. Keep the original strength/curves; increment the recipe version to 2 for new thumbnails and derivatives. Existing originals and older derived files are preserved. The new flat-field test and screenshot review gate this correction; real-photo color tuning remains device QA.

## D016 — One real camera on the Shelf

Accepted 2026-09-24. CameraDefinition holds identity, display copy, supported stocks, default stock and zoom cap; Pocket 01 is the sole available definition and remains included. The controller uses the definition to bound zoom and accept film/camera selections. Unknown cameras and selection during an owned capture are rejected without changing the capture state. Reselecting Pocket 01 keeps a compatible film.

Use a small original SwiftUI vector silhouette and the established graphite/paper typography. No purchasable placeholders, fictional product IDs or alternate hardware are displayed. A single modal presentation value owns Rolls/Shelf navigation; any panel suspends camera activity and closing it restores the correct session. Hardware capture remains in the existing service. Future cameras must implement their behavior before joining the catalog.

## D017 — Explicit export and local preferences

Accepted 2026-09-24. Only an explicit Save action requests Photos [add-only authorization](https://developer.apple.com/documentation/photos/phphotolibrary/requestauthorization(for:handler:)); there is no Photos read permission. A denied or restricted request leaves the original in Rolls and explains recovery. Create a full-resolution, orientation-normalized, location-free film JPEG using the existing engine, then copy it to an independent UUID export folder. The storage actor holds a per-photo deletion lease while rendering yields, and rejects duplicate preparation. Once copied, deleting the Rolls entry cannot break Photos or another app's pending read.

Keep share copies until UIKit's [activity completion callback](https://developer.apple.com/documentation/uikit/uiactivityviewcontroller/completionwithitemshandler-swift.property), including cancellation; do not delete on a SwiftUI disappearance. Associate callbacks with their originating operation so a late callback cannot replace a newer result. Photos completion releases its copy on success or failure. Startup retries cleanup of app-owned export folders older than 24 hours, covering interrupted activities without blocking library access. This is cache data, separate from durable originals.

Persist only shutter haptics (on), optional mechanical sound (off) and shake development (on) in app-owned UserDefaults. A shared main-actor preferences object feeds feedback and development; the in-development shake toggle persists the same preference. Simulator tests use isolated suites. Declare UserDefaults reason CA92.1 and retain FileTimestamp C617.1 for app-container recovery/cache expiry, per Apple's [required-reason API definitions](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons). Settings explains local storage, device backups, exported copies, deletion and absence of analytics/accounts. Full physical Photos, share-extension, silent-mode and motion acceptance stays pending.

## D018 — Defer purchases from the first release candidate

Phase 10 is deferred under its existing acceptance gate. The free capture/develop/film/Rolls/export core passed machine tests, but physical stability has not been measured and no paid cameras or product definitions exist. Omit StoreKit, product identifiers, restore buttons and paywalls from this release candidate. Pocket 01 and all three implemented films remain included. A future monetization phase needs tested core quality, concrete paid behavior, App Store Connect products and sandbox/device purchase evidence. Continue independent hardening and release preparation now; this deferral is not a claim that purchases are implemented.

## D019 — Release and broader simulator gates

Phase 11 adds an unsigned optimized Release simulator build, then inspects the actual app bundle for camera/add-only Photos strings, deployment/family settings, bundled privacy manifest and absence of simulator-only fixture strings. Debug source conditionals alone are insufficient release evidence. CI discovers two distinct available iPhones on supported runtimes, preferring compact and large model families when present. Do not claim a specific screen size until the selected simulator and screenshots are inspected; no missing hard-coded model is required.

The full suite runs on the first phone, with launch/largest-text/native-sharing UI coverage repeated on the second. Settings rows explicitly reserve 44pt. New controller tests cover backgrounding during startup and durable saving. These machine gates supplement, rather than replace, physical permission flows, VoiceOver, lowest-supported-OS testing, device memory and thermal measurements. No unmeasured Metal optimization or analytics is introduced.

## D020 — Final identity and release links

Use an original geometric aperture-P app icon, committed as an opaque 1024px image with its generator and SVG source. Xcode derives iPhone icon sizes from the [single-size asset](https://developer.apple.com/documentation/xcode/configuring-your-app-icon). A named graphite [launch background](https://developer.apple.com/documentation/bundleresources/information-property-list/uilaunchscreen) matches the camera's initial surface. Version 1.0.0 identifies the first release candidate; distribution still requires all manual gates.

Settings exposes real HTTPS support/privacy links when configured through build settings. Reject missing, local, credential-bearing, non-HTTPS and placeholder values. The delivery workflow must refuse signed builds without real URLs; development may leave them empty without showing customers a fake destination. Apple requires an accessible in-app privacy policy link under [review guideline 5.1.1](https://developer.apple.com/app-store/review/guidelines/#privacy). Owner supplied public publisher POCKETROLL and support endriartono1@gmail.com; legal seller identity remains an Apple account field.

Declare `ITSAppUsesNonExemptEncryption` false because the implemented app uses Apple OS frameworks/file protection and has no custom or third-party cryptography. This follows Apple's [technical encryption guidance](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations); the owner must still review final submission answers. The iPhone-only build setting is applied directly to targets because XcodeGen's iOS target preset otherwise overrides a project-level value.

## D021 — Explicit delivery modes and Windows owner setup

Keep first-release scope fixed at the included camera and films. Prepare a manual macOS delivery workflow with three explicit modes: unsigned archive by default, signed export, and intentional App Store Connect upload. None submits for review or releases the app. A numeric unused build number, public HTTPS privacy/support URLs, valid profile, matching team/certificate and secure keychain import gate signing. The profile must target the explicit app ID, be unexpired and have distribution rather than debug/device-list capabilities. Credentials never enter Git or artifact staging.

Use a temporary hosted-runner keychain and restore its previous search list afterward. Clean up owned files on normal success/failure; the hosted VM lifecycle covers abrupt process termination. Retain private archive/log artifacts for seven days. The owner wizard generates an encrypted CSR/key and P12 using Git for Windows OpenSSL outside the repository, prompts locally for passwords, and streams required secrets to GitHub. It preserves existing signing files and records only public configuration in an ignored resume file. Do not execute the interactive owner steps on the user's behalf.

The portable preflight/profile tests prove only validation policy. Actual archive/signing/upload gates remain pending until macOS execution and Apple account actions succeed. GitHub's billing restriction permits independent preparation but does not waive Phase 12's Apple build/test gate. Base references: [GitHub macOS signing](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications), [Apple profile creation](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile), [Apple upload workflow](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds).

## D022 — Personal Codemagic becomes the Apple build authority

Accepted 2026-09-24. GitHub could not allocate Phase 12's macOS runner because of an account billing/spending restriction, and the owner cannot use paid GitHub macOS Actions. Keep GitHub private source and historical run evidence, but make both GitHub macOS workflows dispatch-only. `codemagic.yaml` is the active macOS build definition. Use `mac_mini_m2`, eligible for Codemagic's personal free allocation, and current stable `xcode: latest`. Keep all Codemagic workflows manual initially; this prevents duplicate and documentation-only builds while preserving the ability to run at reviewed candidate commits. Reconsider selective push triggers only after a measured build cost and successful first run.

Port the proven Release audit and two-simulator test sequence without signing to `ios-ci`. Separate unsigned iPhoneOS archive, signed IPA export and explicit TestFlight upload into three further workflows. The signed workflows alone import an encrypted Codemagic `ios_delivery` group. Reuse the existing release driver and profile/keychain validation; its environment contract is unchanged. Codemagic's project-wide build counter supplies a distinct number for each release workflow run. The owner wizard's stage logic now guides secure clipboard entry into Codemagic, while its unused GitHub write helpers remain inherited from the common wizard library. Prior D021 GitHub delivery architecture is historical and superseded here. None of this is a claim that Codemagic, archive, signing or upload has executed.

## D023 — Keep optional audio preparation off the camera UI actor

Accepted 2026-09-24. On Codemagic M2/Xcode 26.6, relaunching with optional sound enabled repeatedly left XCTest unable to query the app for roughly three minutes. Bare relaunch, Settings-open relaunch and a screenshot with sound off passed quickly. Removing only the synchronous `AVAudioPlayer.prepareToPlay()` call made the sound-enabled repro pass in 38 seconds; [Apple documents](https://developer.apple.com/documentation/avfaudio/avaudioplayer/preparetoplay%28%29) that this call activates the audio session and acquires audio hardware. Keep ambient-category and player preparation on a serial audio actor so the camera UI remains responsive. Queue prepare, shutter and suspend in order; omit sound that would arrive more than 350 ms after the shutter rather than playing a conspicuously late effect. The focused sound regression passed in [Codemagic build 10](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab51518ad0af8544f4463de); full CI and physical audio QA remain pending. Temporary diagnostic probes and logs were removed.

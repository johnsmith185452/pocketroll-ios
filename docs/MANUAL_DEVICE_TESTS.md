# Manual iPhone test plan

All entries start PENDING. For each run record date, tester, commit/build number, iPhone model, iOS version, result and observations. Simulator evidence must be labeled separately. Do not replace device results with compilation results.

| Area | Required scenario and expected behavior | Status |
| --- | --- | --- |
| Permissions | Fresh install: grant/deny camera; restricted access; change in Settings; usable recovery without losing data | PENDING |
| Camera | Cold/warm launch, supported lenses, preview aspect/orientation, tap focus, zoom bounds, flash on/off/auto as supported | PENDING |
| Capture | Rapid taps, low light, capture interruptions, correctly oriented full-resolution original, no duplicate/lost photos | PENDING |
| Lifecycle | Lock/unlock, background/foreground, audio/camera interruption, app termination during processing/development/storage | PENDING |
| Feedback | Mechanical shutter haptics, unsupported-haptics fallback, sound preference, silent-mode behavior and audio interruptions | PENDING |
| Ejection | Small/large screens, hardware safe areas, physical timing and occlusion, no cutout interaction assumptions | PENDING |
| Development | Time-only, hold, gentle shake, no motion permission/data, background/resume, progress boundaries and single completion | PENDING |
| Accessibility | VoiceOver capture/develop/export, large text, contrast, Reduce Motion, 44pt targets, non-shake path | PENDING |
| Films | Skin tones/highlights/shadows, portrait/landscape images, repeat selections, original remains identical | PENDING |
| Rolls | Relaunch persistence, favorite, detail, deletion, cancellation, low storage and recovery, orphan-file handling | PENDING |
| Photos | Add-only authorization, deny/regrant, correct output/orientation, write failure, no false success message | PENDING |
| Sharing | Share/cancel, temporary-file lifetime, correct resolution and film, exported metadata policy | PENDING |
| Performance | Time camera startup/capture/processing, memory under repeated capture, smooth Rolls scrolling, extended thermal session | PENDING |
| Purchases | Only if implemented: sandbox purchase/restore/cancel/pending/revocation/offline; usable free camera | PENDING |
| Distribution | Install TestFlight build, fresh install and upgrade without metadata/image loss | PENDING |

Physical-device QA is required before claiming the corresponding hardware feature works or the application is production-ready. Other independent development may proceed while this matrix is pending.

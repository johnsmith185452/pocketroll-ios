# Physical performance acceptance

Status: **PENDING — no physical measurements.** CI timings describe a shared simulator runner and are not device benchmarks.

Use a signed TestFlight build. Record its commit/build, iPhone model, iOS version, battery level, Low Power Mode, available storage and ambient conditions. Test at least the oldest supported device available and a recent device; include iOS 18 before claiming that runtime was tested.

| Scenario | Measurement and acceptance |
| --- | --- |
| Startup | Record 10 cold launches and 10 foreground resumes. Measure until preview and shutter are usable; record median and slowest. Investigate delays over 2 seconds cold or 1 second warm as provisional targets, not already-passed guarantees. |
| Capture | Take 30 photos with flash off, then supported flash modes. Time shutter to the first ejecting print. Record failures, duplicates and slowest delay. No lost/duplicate original is acceptable. |
| Development | Complete by waiting, holding and optional shaking. Background for 30 seconds halfway through. Progress must pause and finish once after return. |
| Film/export | On a full-resolution capture, select each film 10 times, then save and share. The UI must remain responsive. Record export time and verify orientation/resolution. No interactive action may repeatedly process the full original. |
| Rolls | Review 100+ kept prints while scrolling and changing favorites/films. Record visible stalls or thumbnail failures. Relaunch and verify saved selections. |
| Sustained session | Capture/develop/export repeatedly for 20 minutes. Record heat, thermal warnings, battery change, camera interruption and app termination. Stop if iOS warns of overheating. |
| Memory/storage pressure | Test with other apps active and with low available storage. A save failure must retain the pending original and allow retry. Collect TestFlight crash feedback if iOS terminates the app. |

For detailed memory, frame pacing and thermal diagnosis, use Instruments on an authorized real Mac/device session when available. Do not install unofficial Apple tools on Windows. Preserve only non-sensitive timings and redacted diagnostics in the repository; never upload private captures automatically.

Current safeguards: one serial camera owner; actor-isolated image/storage work; lazy reused CIContext; 1400px previews; 360px thumbnails; 6-image/24MiB preview cache; cache clearing on memory warnings; explicit full-resolution export; motion sampling only during active development; original-first persistence and deletion recovery. These implementation facts are not measured performance results.

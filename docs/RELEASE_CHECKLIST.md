# Release checklist

Release readiness: **FAIL — active development, not ready for distribution.**

During phases 13–14 freeze feature work. Each item must have PASS, FAIL or MANUAL ACTION REQUIRED with evidence for the release commit. A planned implementation is not a pass. Reassess current Apple requirements when release preparation begins.

| Check | Status | Evidence / action |
| --- | --- | --- |
| Bundle ID registered and matches app | MANUAL ACTION REQUIRED | Provisional `com.endriartono.pocketroll`; owner must verify in Apple account |
| Version and build number | FAIL | Development 0.1.0 (1); select release version and unique upload build |
| Signing team/certificates/profiles | MANUAL ACTION REQUIRED | Apple Developer access and secure CI configuration |
| Entitlements and capabilities | FAIL | Final audit after feature implementation; no unnecessary capabilities |
| Camera usage description and flow | FAIL | Usage text and contextual permission handling implemented and tested with substitutes; physical authorization/capture QA pending |
| Photos usage description and flow | FAIL | Add-only usage text, authorization/error handling implemented; Apple compile/tests and physical QA pending |
| Privacy manifest and required-reason APIs | FAIL | No collection/tracking; FileTimestamp C617.1 and UserDefaults CA92.1 declared. Final release API/data-flow audit pending |
| Privacy policy and store data disclosures | MANUAL ACTION REQUIRED | Owner contact/support/privacy URLs and final disclosures |
| StoreKit | FAIL | Deferred until core stable; omit monetization from release if gate unmet |
| Icons and launch experience | FAIL | Final original app icons and launch review pending |
| Debug code and release logging | FAIL | Audit release build for test paths, sensitive logs and placeholders |
| Unit/UI tests and current macOS CI | FAIL | Phases 0–8 passed CI; final release-commit suite still required |
| Known bugs | FAIL | Review `KNOWN_ISSUES.md`; close release blockers |
| Accessibility and device QA | FAIL | Complete manual matrix on supported devices |
| Performance and thermal behavior | FAIL | Measured real-device evidence required |
| Archive readiness | FAIL | Real Release archive not attempted |
| TestFlight credentials and app record | MANUAL ACTION REQUIRED | Apple Developer/App Store Connect setup |
| TestFlight build upload/install | FAIL | Real upload and physical install not attempted |
| App Store name, subtitle, description, keywords | MANUAL ACTION REQUIRED | Draft and owner review during release preparation |
| Screenshots, age rating, pricing, territories | MANUAL ACTION REQUIRED | Capture final device UI and complete App Store Connect fields |
| Submission and release authorization | MANUAL ACTION REQUIRED | Final owner/account action after all technical gates |

No archive, signing, TestFlight or App Store success may be claimed without actual Apple-platform evidence. Store secrets only in GitHub Secrets when genuinely needed; never source control or logs.

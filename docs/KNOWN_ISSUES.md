# Known issues and limitations

| ID | State | Issue | Gate / next action |
| --- | --- | --- | --- |
| F001 | RESOLVED | Initial code compiled and launched in the simulator | [Phase 0 CI](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c0`, passed |
| F002 | MACHINE GATES PASSED | Core through Photos/share export and preferences passed build/unit/UI gates | Hardening and release preparation remain; native hardware/integration QA is pending |
| F003 | RESOLVED | Bright grain outliers are visible in film previews, especially 360px Rolls thumbnails | Run 35962452600 reproduced 107–109-level outliers. Recipe v2 premultiplies random RGBA before the matrix; the regression, full suite and fresh film/Rolls screenshot review passed in run 35963780385 |
| T001 | OBSERVED ONCE | Phase 4 normal-motion simulator UI test missed a capture tap during slow UI queries; exact cause unconfirmed | Unchanged repeat and final three-capture test passed. Keep the repeated-capture regression flow and inspect artifacts if this recurs |
| T002 | RESOLVED | Phase 11 native Copy locator searched Button instead of the observed Cell; Rolls test tapped offscreen Delete without scrolling, and its actual label was only 20pt high | Correct locator, explicit foreground detail scroll and 44pt label; 9 primary and 4 secondary UI tests passed in run 35970948367 |
| R002 | RESOLVED | Actual Release bundle advertised iPad because XcodeGen target presets overrode the project-level device family | Set iPhone family on each target; strict actual-bundle audit and full suite passed in run 35972950869 |
| R001 | RELEASE BLOCKER | Bundle ID registration, signing team, icon assets, signed archive and distribution are unverified | Phases 12–14 and owner Apple account actions |
| C001 | HISTORICAL BLOCKER / MIGRATED | GitHub rejected Phase 12 macOS job before runner allocation: failed recent payments or spending limit | GitHub macOS workflows are manual references. Personal Codemagic is connected and builds run; current `ios-ci` is blocked by T003 |
| T003 | REPRODUCED / INVESTIGATING | First Codemagic M2/Xcode 26.6 `ios-ci` run passed Release audit and 56 unit tests, then timed out querying the app after the settings UI test relaunched it; eight other primary UI tests passed | Isolated original test and sound-only plus screenshot both reproduced. Bare relaunch, Settings-open relaunch and screenshot without changed preferences passed; both preference changes without screenshot caused a long delay. Inspect tagged audio preparation trace in [current diagnostic build](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab5044b30e084b9986a78b6), fix and rerun full CI. [Initial failure](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab4f123f1f4550f93d7c638) |
| Q001 | PENDING | No physical iPhone QA or performance evidence | Execute manual test matrix when a device build is available |

CI failures belong here when persistent or externally blocked. Close issues with a concrete fix/evidence; preserve historical context in commits rather than claiming unrun checks passed.

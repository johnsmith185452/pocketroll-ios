# Known issues and limitations

| ID | State | Issue | Gate / next action |
| --- | --- | --- | --- |
| F001 | RESOLVED | Initial code compiled and launched in the simulator | [Phase 0 CI](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c0`, passed |
| F002 | IN DEVELOPMENT | Capture, development and films passed CI; Rolls is implemented awaiting CI; export UI remains planned | Finish phase gates through 9; hardware remains unverified |
| F003 | UNDER DIAGNOSIS | Bright grain outliers are visible in film previews, especially 360px Rolls thumbnails | Uniform-midtone regression at 128/360px added in `8023c60`; run 35962452600 measures the unchanged recipe. Investigate random-generator alpha premultiplication, correct with evidence, version derived files and review new screenshots before Phase 7 passes |
| T001 | OBSERVED ONCE | Phase 4 normal-motion simulator UI test missed a capture tap during slow UI queries; exact cause unconfirmed | Unchanged repeat and final three-capture test passed. Keep the repeated-capture regression flow and inspect artifacts if this recurs |
| R001 | RELEASE BLOCKER | Bundle ID registration, signing team, icon assets, signed archive and distribution are unverified | Phases 12–14 and owner Apple account actions |
| Q001 | PENDING | No physical iPhone QA or performance evidence | Execute manual test matrix when a device build is available |

CI failures belong here when persistent or externally blocked. Close issues with a concrete fix/evidence; preserve historical context in commits rather than claiming unrun checks passed.

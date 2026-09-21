# Known issues and limitations

| ID | State | Issue | Gate / next action |
| --- | --- | --- | --- |
| F001 | RESOLVED | Initial code compiled and launched in the simulator | [Phase 0 CI](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c0`, passed |
| F002 | EXPECTED IN PHASE 2 | Camera architecture is implemented and compiled; ejection, development, films, Rolls and export are not yet implemented | Follow phases 3–9; hardware remains unverified |
| R001 | RELEASE BLOCKER | Bundle ID registration, signing team, icon assets, signed archive and distribution are unverified | Phases 12–14 and owner Apple account actions |
| Q001 | PENDING | No physical iPhone QA or performance evidence | Execute manual test matrix when a device build is available |

CI failures belong here when persistent or externally blocked. Close issues with a concrete fix/evidence; preserve historical context in commits rather than claiming unrun checks passed.

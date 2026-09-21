# Known issues and limitations

| ID | State | Issue | Gate / next action |
| --- | --- | --- | --- |
| F001 | OPEN | Initial code has not yet been compiled by Xcode | Phase 0 macOS CI must run and pass before advancing |
| F002 | EXPECTED IN PHASE 0 | App displays the foundation screen; camera and remaining features are not implemented | Follow phases 1–9; do not describe this as a working camera |
| R001 | RELEASE BLOCKER | Bundle ID registration, signing team, icon assets, signed archive and distribution are unverified | Phases 12–14 and owner Apple account actions |
| Q001 | PENDING | No physical iPhone QA or performance evidence | Execute manual test matrix when a device build is available |

CI failures belong here when persistent or externally blocked. Close issues with a concrete fix/evidence; preserve historical context in commits rather than claiming unrun checks passed.

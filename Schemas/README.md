# Schemas

JSON Schema files used to validate game profiles. The human readable description lives in `docs/PROFILE_SCHEMA.md`; the two must stay in step.

Changing the schema version needs maintainer approval.

| File | Contents |
|---|---|
| `profile.v1.schema.json` | JSON Schema (draft 2020-12) for profile schema version 1 |
| `allowlists/environment.json` | Environment variables a profile may set |
| `allowlists/dependencies.json` | Dependencies a profile may request (empty until installer sources are reviewed) |
| `allowlists/dlls.json` | DLLs a profile may override |

The Swift validator in `Packages/ProfileKit` is authoritative; its tests check these files match.

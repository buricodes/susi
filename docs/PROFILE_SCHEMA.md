# Game Profile Schema

**Schema version:** 1

A profile describes how to run one game on one configuration. Profiles are **data only**. They can never contain shell commands or scripts. The machine readable schema lives in `Schemas/profile.v1.schema.json`. The Swift validator in `Packages/ProfileKit` is authoritative; its tests fail if the schema file or allowlists drift from it.

---

## 1. Example

```json
{
  "schemaVersion": 1,
  "profileId": "example-game",
  "profileVersion": 3,
  "displayName": "Example Game",
  "identifiers": {
    "steamAppId": 123456,
    "executableSHA256": ["<sha256 of the main executable>"]
  },
  "installation": {
    "method": "steam",
    "executableRelativePath": "ExampleGame/Binaries/Win64/ExampleGame.exe",
    "workingDirectoryRelativePath": "ExampleGame/Binaries/Win64"
  },
  "runtime": {
    "runtimeId": "wine",
    "minimumVersion": "10.0",
    "testedVersions": ["10.0"]
  },
  "graphics": {
    "backend": "dxmt",
    "programOverrides": { "launcher.exe": "wined3d" }
  },
  "dependencies": ["vcrun2022"],
  "launch": {
    "arguments": ["-windowed"],
    "environment": {
      "WINEESYNC": "1"
    },
    "dllOverrides": {}
  },
  "compatibility": {
    "status": "partiallyWorking",
    "testedConfigurations": [
      {
        "macModel": "Mac14,2",
        "chip": "M2",
        "macOSVersion": "15.1",
        "runtimeVersion": "10.0",
        "testedOn": "2026-10-01",
        "testRecord": "test-records/example-game/2026-10-01.json"
      }
    ],
    "knownIssues": [
      { "summary": "Cutscenes play without audio", "severity": "minor" }
    ],
    "workarounds": []
  }
}
```

Values above are illustrative, not tested results.

---

## 2. Fields

| Field | Type | Required | Rules |
|---|---|---|---|
| `schemaVersion` | integer | yes | Must equal a version the app supports |
| `profileId` | string | yes | Lowercase letters, digits and hyphen only; 3 to 64 characters |
| `profileVersion` | integer | yes | Increments on every change |
| `displayName` | string | yes | Max 120 characters; treated as untrusted plain text |
| `identifiers.steamAppId` | integer | no | Positive integer |
| `identifiers.executableSHA256` | array of string | no | 64 hex characters each |
| `installation.method` | enum | yes | `localInstaller`, `existingFolder`, `steam` |
| `installation.executableRelativePath` | string | yes | Relative, forward slashes, no `..`, must end in `.exe` |
| `installation.workingDirectoryRelativePath` | string | no | Relative, no `..` |
| `runtime.runtimeId` | string | yes | Must match an adapter the app has |
| `runtime.minimumVersion` | string | no | Version string |
| `runtime.testedVersions` | array of string | no | Version strings |
| `graphics.backend` | enum | yes | `wined3d`, `dxmt`, `d3dmetal`, `dxvk` (`dxmt` added 2026-10-12, ADR 0008) |
| `graphics.programOverrides` | object | no | Program file name (letters, digits, space, `.`, `_`, `(`, `)`, `-`, ending `.exe`) to backend, for programs that need a different backend from `graphics.backend`; at most 16 entries (added 2026-10-13, non breaking) |
| `dependencies` | array of enum | no | From the reviewed dependency allowlist only |
| `launch.arguments` | array of string | no | Max 32 entries, max 256 characters each, no NUL characters |
| `launch.environment` | object | no | Keys from the environment allowlist only |
| `launch.dllOverrides` | object | no | Keys from the DLL allowlist (`Schemas/allowlists/dlls.json`); values `native`, `builtin`, `native,builtin`, `builtin,native`, `disabled` |
| `launch.programArguments` | object | no | Program file name (as in `graphics.programOverrides`) to launch options, for programs another program starts, such as a game started by its store; at most 16 programs, 32 options each. An option starts with `-` and holds only letters, digits and `_ . , : = + -` (added 2026-12-24, non breaking, ADR 0029) |
| `compatibility.status` | enum | yes | `verified`, `partiallyWorking`, `knownIssues`, `untested`, `incompatible` |
| `compatibility.testedConfigurations` | array | required if status is not `untested` | Each entry links to a test record |
| `compatibility.knownIssues` | array | no | `summary` (max 200 characters), `severity` (`minor`, `major`, `blocker`) |
| `compatibility.workarounds` | array of enum | no | Each references an allowlisted, declarative setting (`Schemas/allowlists/workarounds.json`); never free form commands (allowlist opened 2026-10-25, non breaking, ADR 0022) |

---

## 3. Validation rules

1. Unknown fields anywhere are rejected (`additionalProperties: false`).
2. Maximum file size 64 KB.
3. Paths are resolved against the game root and must stay inside it after resolving symlinks.
4. `status: verified` requires at least one tested configuration with a test record that exists and passed.
5. Environment keys must be on the allowlist (`Schemas/allowlists/environment.json`). Values max 256 characters.
6. Dependencies must be on the allowlist (`Schemas/allowlists/dependencies.json`), each mapped to a reviewed, checksummed installer source.
7. There are no fields for commands, scripts, URLs to execute, registry files to import from arbitrary locations, or hooks. Adding any such field requires a security review and an ADR.

---

## 3a. Current restrictions (schema version 1)

These follow from the rules above while parts of the system do not exist yet:

* **Test records are checked when the validator has them.** The app's catalogue and the repository test give `ProfileValidator` a `TestRecordLoader`. Each tested configuration's record must then exist, be valid (`docs/TESTING.md` section 2.3), name the same profile id and version, match the configuration (Mac, chip, macOS, runtime, date, graphics settings) and have tested a program listed in `identifiers.executableSHA256`. The status must follow from the steps: `verified` needs every step passed, `partiallyWorking` needs launch and play passed, `knownIssues` needs a failed step, `incompatible` needs play not passed.
* **`verified` needs records.** A validator without a loader (for example for profiles the app builds for the user's own games) refuses `verified` rather than trusting it (`CLAUDE.md` golden rule 1). The JSON Schema file leaves `verified` out for the same reason.
* **Dependencies allowlist:** `vcrun2022` (Microsoft Visual C++ Redistributable 2015 to 2022, x64 and x86), from Microsoft's download site, and `winemono` (Wine Mono 10.4.1, .NET support), from WineHQ, each with a pinned SHA 256 hash (`Packages/RuntimeKit/README.md`, Windows components; `winemono` added 2026-10-15, non breaking). Anything else is rejected.
* **Workarounds allowlist:** `rdr2-direct3d12` (sets `<API>` to `kSettingAPI_DX12` in Red Dead Redemption 2's `Documents/Rockstar Games/Red Dead Redemption 2/Settings/system.xml`). Each workaround is one reviewed value in one named settings file inside the prefix's private Documents (ADR 0019), applied before every launch; Susi never writes through a Documents folder that is a link or lacks its `.susi-private` marker (ADR 0022). Additions need review.
* **Environment allowlist:** `WINEESYNC`, `WINEMSYNC`. **DLL allowlist:** `d3d9`, `d3d10core`, `d3d11`, `dxgi`. Additions need review.
* **Text fields** (`displayName`, `macModel`, `chip`, issue summaries) reject control characters.
* **Paths** must not contain backslashes or colons, so Windows style and drive letter paths are rejected. Test records must be inside `test-records/<profile id>/`.

---

## 4. Versioning

* Breaking changes increment `schemaVersion` and require a migration in `ProfileKit` with tests.
* Non breaking additions still require a schema review.
* Each profile change increments `profileVersion` so that compatibility results can be tied to a specific profile revision.

---

## 5. User overrides

A user's library entry can reference a catalogue profile and override a limited set of fields (`launch.arguments`, `graphics.backend`, `runtime.runtimeId`). Overrides are validated with the same rules. A game using overrides is shown as "Custom configuration" rather than inheriting the catalogue status.

# ProfileKit

Reads and strictly validates game profiles (roadmap item P1.5; FR-PRF-01, FR-PRF-04, FR-PRF-05). Depends only on `CoreModels`. The format is defined in `docs/PROFILE_SCHEMA.md`.

Profiles are untrusted input: they may come from anyone. The only way to get a `ValidatedProfile`, the type the launcher will accept, is `ProfileValidator.validate(_:)`.

## Types

| Type | Purpose |
|---|---|
| `ProfileValidator` | Checks size, schema version, unknown fields, types and every rule, then returns a `ValidatedProfile` |
| `ValidatedProfile` | A profile that passed. Its initialiser is internal, so other modules cannot create one. Resolves executable and working directory paths inside a game folder |
| `ProfileDocument` | The decoded profile, with nested types for each section |
| `ProfileRules` | Every limit and allowlist in one place |
| `ProfileValidationError` | Errors naming the exact field, conforming to `UserFacingError` |
| `ProfileCatalogue` | Loads every profile in a folder through the validator (invalid files are skipped and listed as rejections) and finds one by executable fingerprint |
| `ExecutableFingerprint` | SHA 256 of a file, read in 1 MB chunks |
| `TestRecord`, `TestRecordLoader` | A compatibility test record (`docs/TESTING.md` section 2.3) and its strict loader. Given a loader, `ProfileValidator` checks every tested configuration against its record and the status against the record's steps |

## How validation works

1. **Size.** Over 64 KB is rejected before parsing.
2. **Schema version.** Read first on its own, so a profile for another version gets a clear "unsupported version" error instead of a confusing list of unknown fields.
3. **Strict decoding.** Swift's `Codable` normally ignores unknown keys. Every type here decodes through `container(strictlyKeyedBy:)` (`StrictDecoding.swift`), which compares the keys present with the type's `CodingKeys` and reports the first unknown one with its full path, for example `compatibility.testedConfigurations[0].extra`. Field lists exist only in `CodingKeys`, so there is no second list to keep in step.
4. **Rules.** `ProfileChecks` applies the rules in `docs/PROFILE_SCHEMA.md`, one small function per section.
5. **Paths at launch time.** `executableURL(inGameFolder:)` resolves symbolic links on the part of the path that exists, then checks the result is still inside the game folder. Broken links are refused, because their target could be created later outside the folder. This is needed because `URL.resolvingSymlinksInPath()` does nothing when the full path does not exist yet.

## Schema files

`Schemas/profile.v1.schema.json` and `Schemas/allowlists/*.json` describe the same rules for other tools. `SchemaFileConsistencyTests` reads them and fails if their lists or limits differ from `ProfileRules` and the Swift enums. Rules JSON Schema cannot express (symlinks, `verified` needing test records) live only in Swift.

## Tests

`TestRecordTests` covers record loading and the link between records and statuses. `ProfileRuleTests` and `ProfileValidatorTests` start from one valid sample (`ProfileSamples`) and change one field at a time to a malicious or invalid value: path traversal, absolute and Windows paths, unknown fields such as `script` or `postInstallHook`, oversized values, NUL characters, injection strings, environment variables such as `DYLD_INSERT_LIBRARIES`, and unknown DLLs.

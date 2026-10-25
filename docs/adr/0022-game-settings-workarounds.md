# ADR 0022: Allowlisted game settings workarounds

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 25
* **Deciders:** maintainer (buricodes), asked whether profiles may set a value in a game's settings file ("whatever best")
* **Related requirements:** FR-PRF-01, ADR 0019, ADR 0021, `docs/PROFILE_SCHEMA.md`, `SECURITY.md`

## Context

Red Dead Redemption 2 picks its graphics interface from `Documents/Rockstar Games/Red Dead Redemption 2/Settings/system.xml`. Without `<API>kSettingAPI_DX12</API>` it uses Vulkan and stops with `ERR_GFX_STATE` in Susi; it has no launch option for this. The profile format already reserved `compatibility.workarounds` for "allowlisted, declarative settings", empty until now. Profiles are data, never scripts (`CLAUDE.md` golden rule 6), and game specific behaviour belongs in profiles (rule 9).

## Options considered

1. **Leave it to the user.** Every new player hits the error first.
2. **Let profiles name any file, element and value.** Flexible, but profiles could then write anywhere in a prefix's Documents.
3. **An allowlist of reviewed workarounds, each one value in one named settings file, referenced from `compatibility.workarounds`.**

## Decision

Option 3.

* `WorkaroundID` (`CoreModels`) lists the allowed workarounds; `Schemas/allowlists/workarounds.json` and the JSON Schema mirror it (checked by tests). Each maps, in `GameSettingWorkarounds` (`PrefixKit`), to a file relative to a Windows user's `Documents`, an XML element path and a value. First entry: `rdr2-direct3d12`.
* Before a catalogue game starts, Susi applies its workarounds in the game's prefix (Steam's for Steam games): an existing file gets only that element's text replaced; a missing file gets a minimal file holding just that element.
* It writes only into `Documents` folders that are real folders with Susi's `.susi-private` marker (ADR 0019), so it can never reach the Mac's own Documents, where other tools keep saves.

## Consequences

* RDR 2 starts on Direct3D 12 for new players. Its settings are touched on every launch, so a player who switches to Vulkan in the game is switched back; that is the point while Vulkan fails.
* Whether RDR 2 accepts the minimal file on a first start is not yet tested on real hardware; an existing file was.
* Each new workaround is a reviewed code and allowlist change, like a new dependency.

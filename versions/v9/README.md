# v9 editable source snapshot

This directory contains the complete v9 runtime plus its baseline, patch builder and deterministic simulation tests. No personal feedback, runtime health files or credentials are included.

## Files

- `IncubationHub_v9.client.luau`: complete executable snapshot.
- `baseline_v8.luau`: exact input used by the v9 builder.
- `patch.py`: generates the v9 runtime from the baseline.
- `verify.mjs`, `app_mock.luau`: compilation and simulation harness.
- `verification.txt`: the 40-check result, including accelerated two-hour idle scheduling.

## Reproduce

Requires Python 3 and Node.js with npm:

```sh
npm install
npm run build
npm test
```

Tests do not connect to Roblox and do not reproduce actual Android rendering, network failure or device memory pressure. They do not establish a disconnect cause or certify a live executor.

The normal loader still reads `src/IncubationHub.client.luau` on the main branch. This directory is a fixed v9 reference for review and rollback; it does not replace that entry point.

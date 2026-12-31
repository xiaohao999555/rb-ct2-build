# Change history

## v8 — Android compatibility preparation

- On-screen bootstrap before runtime initialization; captured startup failures.
- Removed optional Breed/Feed/SellEggs remote startup dependencies.
- Input routing falls back after actual method failure and preserves down/up ownership.
- Touch layout, orientation and soft-keyboard sizing; 40-second no-fish diagnostic deadline.
- Retains capture equipment verification, inventory confirmation and serialized maintenance.

Validation: 73 compile, deterministic simulation and data-source lifecycle checks. No live Delta/Android validation. The environment does not include standalone luau-analyze.

Runtime commit: `35bbbd27cb88769be71846809a532c133ccd0fe0`.

## v7 — Previous reference

Stored at `versions/IncubationHub_v7.client.luau`, commit `424e140143eb97d9b2b4aeb1717d779c256a2fcc`.
This is a previous baseline for inspection/rollback, not a known-working Android release.

Personal feedback and runtime reports are excluded from this public repository.

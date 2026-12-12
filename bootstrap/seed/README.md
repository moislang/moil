# SnBC seed for the first bootstrap stage

`compiler.mlbc` is the SnBC image of the Mois compiler in `bootstrap/src/`.
It is the first-stage seed proposed in
[ADR-0009](../../docs/decisions/ADR-0009-committed-snbc-seed.md): `make
bootstrap-seed-stage` runs it with `moil run-mlbc`, and it compiles the
current sources without `moil check` or `moil build`.

This file is a generated artifact, not hand-written code. It is produced by
the compiler's own fixed point and must never be edited by hand.

## Provenance

| Field | Value |
|---|---|
| Source revision | Compiler sources committed with this seed, based on `3251638` |
| Producing command | `make bootstrap-seed-refresh` with `MOIL` set to the local `moil v0.3.0` and an isolated `BUILD_DIR` |
| Producing root | Local `moil v0.3.0` built in the sibling Moic checkout; the self-hosted compiler produced the seed |
| Host | `aarch64-apple-darwin` |
| Size | 314847 bytes |
| SHA-256 | `90f6c64b6b51ec074ccb91debc3b4e236efe8ac5a9d2217692e6ca4d6f1d46ee` (also in `compiler.mlbc.sha256`) |

The seed fixed point was checked on `aarch64-apple-darwin` with this local
root binary. This does not establish independent DDC or a clean-room build.

## Update flow

1. Run `make bootstrap-seed-fixed-point`. While it passes, the seed still
   compiles the current sources and does not need to change.
2. When it fails because the sources use a construct the seed cannot compile,
   run `make bootstrap-seed-refresh`, then `make bootstrap-seed-fixed-point`.
3. On Linux x86-64, also run the new seed on the Mois executor
   (`SNL_OUTPUT=build/bootstrap/vm-seed.mlbc build/bootstrap/moil
   bootstrap/seed/compiler.mlbc run`) and require the same SHA-256, because
   the `moil` v0.3.0 C VM miscompares some boolean values there (ADR-0009).
4. Update the provenance table above and add an entry to
   [`evidence.md`](../../docs/roadmap/evidence.md) with the new hash, host and
   `moil` version.

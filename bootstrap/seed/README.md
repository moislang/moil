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
| Source revision | Working tree based on `738c479` for #28 and #169 |
| Producing command | `make bootstrap-seed-refresh` after comparing stage 1 and stage 2 in an isolated build directory |
| Producing root | CI-pinned `moil v0.4.2` and the self-hosted compiler |
| Host | `x86_64-pc-windows-gnu` |
| Size | 572381 bytes |
| SHA-256 | `4d81d33a2a3f2e8724890c717737cec5198a7b8045e1d86528b8d01256210418` (also in `compiler.mlbc.sha256`) |

The previous seed could no longer resolve the current standard library
imports. The two self-hosted images matched byte for byte on Windows.
This check does not establish independent DDC or a clean-room build.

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

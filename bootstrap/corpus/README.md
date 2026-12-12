# Differential corpus, initial slice

`manifest.json` lists accepted and rejected source programs by language area.
Run the harness with compiler binaries obtained from identified Git checkouts:

```sh
python3 scripts/differential-corpus.py \
  --candidate-repo "$MOIL_REPO" --candidate "$MOIL_CANDIDATE" \
  --reference-repo "$REFERENCE_REPO" --reference "$MOIL_REFERENCE" \
  --output-dir build/differential-corpus
```

The harness records each checkout's Git revision, dirty state, compiler hash,
source hash, compilation result, artifact size/hash and timing samples. It
requires the declared acceptance and diagnostic codes for rejected cases. For
accepted cases it compares exact stdout and exit status from the reference
bundle and the Mois executor, and checks the manifest's expected result.
Reference and candidate diagnostics may have different codes; the manifest
records that difference explicitly. `known-divergence` cases lock in observed
runtime gaps without reporting parity. Compiler output and artifact size use
different formats, so those sizes are measurements, not parity assertions.

Run with `--warmups 1 --samples 3` (the defaults) for local measurements.
`--require-clean` rejects a dirty Git checkout for published benchmarks. The
report writes JSON to `report.json` and has no machine-specific compiler path.
Times include process startup and are not normalized across hosts; peak memory
is not instrumented in this slice. A revision and binary hash describe the
inputs but do not prove how a binary was built. Broaden the corpus by adding a fixture and
its expected behavior, then run the harness on each target separately.

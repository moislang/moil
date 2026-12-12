# Clean Git bootstrap comparison

`scripts/bootstrap-clean-git.py` checks out the same pinned commit twice into
separate temporary directories. Each checkout must be clean. The script runs
`bootstrap-check`, `bootstrap-fixed-point` and `bootstrap-native-self` in each
clone, then compares the two SnBC stage images and three native assembly
stages within and across clones. The full comparison currently runs on macOS
arm64.

Supply the predecessor compiler through `MOIL_PREDECESSOR`, built from an
authorized Git checkout. The script records its executable SHA-256, without
writing its path or repository URL to the JSON report. Clone the Moil source
from its Git URL and pass a full commit ID:

```sh
git clone "$MOIL_REPO_URL" moil
cd moil
MOIL_REVISION=$(git rev-parse HEAD)
: "${MOIL_PREDECESSOR:?set to a compiler built from an authorized Git checkout}"
python3 scripts/bootstrap-clean-git.py \
  --repo "$MOIL_REPO_URL" --revision "$MOIL_REVISION" \
  --output build/clean-git-evidence
```

`--check-only` validates both clean clones and `bootstrap-check` without
comparing artifacts. The report labels this weaker claim explicitly. The
output directory contains `run-1.log`, `run-2.log` and `provenance.json`.
Logs are local diagnostic files; they may contain build paths and should be
reviewed before publication. The JSON report contains the commit, host,
gate names, predecessor hash and artifact hashes, with no repository URL or
compiler path.

This procedure demonstrates repeated clean builds from one Git commit on one
host with one predecessor. It does not establish an independent root or DDC.
An independent DDC procedure still needs a separately implemented trusted
compiler chain, an explicit source and binary equivalence contract, and
recorded provenance for both roots.

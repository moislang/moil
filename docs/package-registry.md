# Using mpkg with Moil

[moislang/mpkg](https://github.com/moislang/mpkg) owns the package manager,
project dependencies, registry, source cache and publishing workflow.
Use the [pinned revision](../bootstrap/mpkg.revision) for this preview.
The original [resolver-only revision](https://github.com/moislang/mpkg/tree/4ce6125282fe217a41f5e44d3693d6c15b6129ce)
lacks the CLI and two snapshot inputs. Use the
[client revision](https://github.com/moislang/mpkg/tree/e10491a7ab69db5fa44eab39f7943b6f937f6950)
on `feature/project-client`.

Run these commands from the Moil repository with an unused destination
for the clone. For offline use, substitute the path to the Git bundle
for the GitHub URL.

```sh
git clone --branch feature/project-client https://github.com/moislang/mpkg.git build/mpkg-client
git -C build/mpkg-client checkout --detach "$(cat bootstrap/mpkg.revision)"
make mpkg-compare MPKG_REPO=build/mpkg-client
```

Use a matching compiler with the [bundled library](workflows/releases.md#using-the-bundled-library).
On native POSIX hosts with a supported linker, run these commands from
the mpkg checkout with Moil on PATH.

```sh
make test
make test-native
make install PREFIX="$HOME/.local"
mpkg --help
```

Run `mpkg` directly from the project directory for all package operations.
Moil reads the locked dependencies from the local cache during compilation.

On Windows compile the client once with `moil build Main.moi -o mpkg.mlbc`
in the mpkg checkout. Run `./mpkg.ps1` beside that image. Set `MOIL` to
the full path of `moil.exe` if necessary. The PowerShell driver creates
directories and executes the compiler argument vectors produced by Moi.
The VM supports a local registry with one writer. Native publication uses
process locks for local files or conditional HTTPS writes via curl. The
legacy registry call remains for existing binaries.

## Project commands

```sh
mpkg new demo-app
cd demo-app
mpkg check
mpkg build --release
mpkg run
mpkg metadata --format-version 1
```

Use `mpkg init [name]` in an existing directory. The default entry is
`Main.moi` under `source.dir`. Add test files there for `mpkg test`.
Pass arguments after `--`. For example, `mpkg test -- --report json`
selects the compiler's JSON reporter. A release build uses `--opt speed`.

An optional `mpkg.workspace` lists relative member directories, one per
line. Use `.` for the workspace root. Each member keeps its own
`moislang.properties`, lock and cache. Use `--package <root.package>`
to select a single member for execution or extra arguments. Use `--plan`
to inspect the ordered compiler invocations after dependency preparation.
Metadata version 1 includes member identities, manifest paths, main
targets, dependency edges and each locked export's digest.

## Consume a dependency

From a project with `moislang.properties`, set `MOIL_REGISTRY` to the HTTPS
registry or local directory containing the package. For example, after
publishing the demo.math library in the
[mpkg guide](https://github.com/moislang/mpkg/blob/e10491a7ab69db5fa44eab39f7943b6f937f6950/README.md#publish-and-consume-two-files-locally),
run these commands.

```sh
mpkg add demo.math '^1.0.0'
mpkg fetch --locked --offline
moil build Main.moi -o app.mlbc
```

Commit `mod.deps` and `mod.lock`. Leave the project-local `.moil-*.moipkg`
cache out of version control. Run `mpkg fetch` after checkout and
`mpkg update` when deliberately changing the locked resolution.
Build, index and run can use an already populated project offline without
an mpkg executable. The compiler checks the pinned graph and source digests
before compiling. Use `--locked` to prevent lock creation and `--offline`
to require the existing local cache. A stale lock requires `mpkg update`.
MOISL6019 indicates a malformed manifest
or stale lock. MOISL6020 indicates missing or corrupt cached sources.

## Offline bootstrap contract

Change the resolver, digest and lock rules in moislang/mpkg. The
[adapter](../bootstrap/mpkg-adapt.sed) strips the version search from the
catalog. Moil validates first-discovery order, constraints, reachability,
cycles, uniqueness, LF framing and digests against the pinned rows alone.
The compiler adapter `LockedPackages` maps verified sources into the project
model. `make mpkg-check` verifies the adapted modules offline. Run
`make mpkg-compare MPKG_REPO="$MPKG_REPO"` with a local checkout to check
the revision, shared files and byte-for-byte adaptation without writing.

To refresh the snapshot, set `MPKG_REPO` to a reviewed checkout of
moislang/mpkg. Run the following in the Moil source tree to inspect the
adapted hashes. Review the changes before replacing `bootstrap/mpkg.sha256`.

```sh
stage=$(mktemp -d)
for file in PackageCatalog.moi PackageDigest.moi PackageLock.moi; do
    sed -f bootstrap/mpkg-adapt.sed "$MPKG_REPO/$file" > "$stage/$file"
done
(cd "$stage" && shasum -a 256 PackageCatalog.moi PackageDigest.moi PackageLock.moi)
```

Record the reviewed Git commit in `bootstrap/mpkg.revision` and the adapted
digests in `bootstrap/mpkg.sha256`. Run `make mpkg-sync MPKG_REPO="$MPKG_REPO"`.
The sync checks all three files before copying them. Run `make bootstrap-check`
and the mpkg tests with the resulting compiler.

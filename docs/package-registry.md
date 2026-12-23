# Using mpkg with Moil

[moislang/mpkg](https://github.com/moislang/mpkg) owns the package manager,
project dependencies, registry, source cache and publishing workflow.
Install a native ARM64 Moil build with registry host support. From the
mpkg checkout, run the following commands with that Moil on PATH.

```sh
make test
make install PREFIX="$HOME/.local"
mpkg --help
```

Run `mpkg` directly from the project directory for all package operations.
Moil reads the locked dependencies from the local cache during compilation.

## Consume a dependency

From a project with `moislang.properties`, set `MOIL_REGISTRY` to the HTTPS
registry or local directory containing the package. For example, after
publishing the demo.math library in the
[mpkg guide](https://github.com/moislang/mpkg#publish-and-consume-two-files-locally),
run these commands.

```sh
mpkg add demo.math '^1.0.0'
mpkg fetch --offline
moil build Main.moi -o app.mlbc
```

Commit `mod.deps` and `mod.lock`. Leave the project-local `.moil-*.moipkg`
cache out of version control. Run `mpkg fetch` after checkout and
`mpkg update` when deliberately changing the locked resolution.
Build, index and run can use an already populated project offline without
an mpkg executable. The compiler checks the pinned graph and source digests
before registering import roots. MOISL6019 indicates a malformed manifest
or stale lock. MOISL6020 indicates missing or corrupt cached sources.

## Offline bootstrap contract

Change the resolver, digest and lock rules in moislang/mpkg. Moil carries
only a content-pinned snapshot of these three modules for read-only use.
The compiler adapter `LockedPackages` maps verified sources into the project
model. `make mpkg-check` verifies the adapted modules offline.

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

After updating the pins, run `make mpkg-sync MPKG_REPO="$MPKG_REPO"`.
The sync checks all three files before copying them. Run `make bootstrap-check`
and the mpkg tests with the resulting compiler.

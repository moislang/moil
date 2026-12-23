# Precompile Moi to WebAssembly

With the self-hosted CLI from this revision, compile the
[scalar example](../bootstrap/fixtures/WebAssemblyScalar.moi) from the repository root.

```sh
moil build bootstrap/fixtures/WebAssemblyScalar.moi --wasm -o scalar.wasm
```

The compiler writes a standalone binary with no imports. Load the module
in a WebAssembly engine and call its exports explicitly. In the example,
`main()` returns 42 and `sum(4)` returns 7. The helper `negate` stays internal.

## Preview contract

- The entry file exports `main` and its top-level `public func` declarations
  under their original names. The compiler requires an explicit output path.
- Parameters and results use Wasm i32. Booleans use 0 and 1. Unit returns 0.
  Supported constructs include int/int32 arithmetic, comparisons, bit operations,
  branches, loops, local variables and direct calls.
- Keep values in signed 32-bit range. Arithmetic wraps, shifts use five
  count bits, and division by zero or signed division overflow traps.
- The compiler checks every included function. Unsupported signatures or
  operations report `MOISL7001` with the function name. Objects, strings,
  arrays, closures, asynchronous work, host I/O and WASI are outside the preview.

Run `sh scripts/test-wasm-runtime.sh /path/to/moil` with Node and the native
linker available to validate the standalone module and runtime fixtures.

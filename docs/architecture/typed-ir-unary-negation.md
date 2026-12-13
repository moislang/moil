# Signed integer negation in the typed CFG

The typed CFG represents `-value` with operation 15. Lowering accepts signed
integer operands (`int` and the signed integer type preserved in the IR),
keeps the operand type, and records the operator offset. The verifier requires
a scalar of that type on top of the stack and no collection ownership. Emission
writes the SnBC integer-negation instruction.

This path applies to functions the CFG accepts, which require control flow.
Other functions still use the earlier emission path. `TypedCfgUnaryNegation.moi`
negates in the initializer and again in the `if` then-arm, and `main` returns
42. There is no else arm. `TypedCfgUnaryNegationInvalid.moi` requires
`MOISL4009` for a boolean operand. That program does not reach the CFG
verifier: the failed lower omits the CFG, and direct emission reports the
diagnostic.

After building the compiler, run the gate with the predecessor binary pinned
for bootstrap:

```sh
sh scripts/test-typed-cfg-unary-negation.sh \
  build/bootstrap/mois-bootstrap "$MOIL_PREDECESSOR" build/bootstrap/typed-ir-neg-gate
```

The gate compares stdout and exit status on the Mois VM, the reference
executor, and the native aarch64 binary, and it checks the invalid fixture's
diagnostic.

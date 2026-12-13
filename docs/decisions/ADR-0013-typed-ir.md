# ADR-0013: typed intermediate representation

- Status: proposed
- Date: 2026-12-11

## Context

Code generation emits SnBC from the AST after `buildTypedIr`. The lexer and
parser do not emit SnBC. The typed-IR pass is partial: some functions emit
from it, and the rest still lower the AST during `emitUnit`. The
native backend reads that image and translates its opcodes. Consequently a
backend cannot distinguish a proven type from an unknown one, and some source
errors are discovered only after emission starts. ADR-0012 sets a validated,
backend-independent IR as the boundary between semantics and backends.

## Contract

An IR module owns a stable source span, symbol identity, declared and inferred
types, and functions with ordered basic blocks. Each instruction records its
result type and operands. Calls name a resolved function or dispatch contract,
with concrete generic arguments. Memory operations record layout, ownership
transfer and borrow effects. Branches name blocks, and every block has one
terminator. The verifier rejects unresolved names or types, invalid control
flow, incompatible operands, missing returns and illegal ownership transitions
before either backend receives a module.

Neither SnBC opcode numbers nor target registers or calling-convention details
belong in this IR. Target layout and ABI lowering occur after verification.
Diagnostics retain the original source span through all lowering steps.

## Incremental migration

1. Establish stable file, span and symbol identities and a semantic pass that
   finishes before emission. Define typed IR declarations, blocks and operands
   using those identities.
2. Lower one vertical slice (integer constants, locals, calls, branches and
   returns) from semantic results to IR. Verify it, then emit SnBC from IR.
   Keep the existing path temporarily for unsupported constructs, but label
   those constructs explicitly and do not claim the IR gate is complete.
3. Extend IR coverage to data, generic instantiations, dynamic dispatch and
   ownership. Require every accepted program to pass verification.
4. Make the native backend consume verified IR. Retain SnBC decoding only for
   execution of existing bytecode images, not as the native compiler input.

For each slice, compare SnBC and native behavior with the previous stage and
record fixed-point hashes. The migration gate closes only when no frontend
path writes SnBC directly and no native compiler path decodes SnBC as its IR.

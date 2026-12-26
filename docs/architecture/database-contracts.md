# Database contracts

The preview package `moilang.library.database` executes a batch or one parameterized
query in a transaction. An application supplies an open connection from a
driver distributed separately through [mpkg](https://github.com/moislang/mpkg).
The standard library owns the execution policy. The driver owns the SQL
dialect, parameter binding, row decoding and physical resource handles.

## Calling the executor

The [executable consumer](../../bootstrap/fixtures/projects/databaseContracts/Main.moi)
defines a `ByName` parameter object, a `User` row and a deterministic provider.
Its lookup function binds a name that can contain an apostrophe without
changing the SQL template.

```moi
func lookup(log: Trace, name: string): Result<User[], DatabaseError> {
    let executor = TransactionExecutor<ByName, User>()
    let connection: Connection<ByName, User> = TestConnection(log)
    return executor.query(connection, "select id, name from users where name = ?", ByName(name))
}
```

The question mark belongs to this provider's dialect. Use the placeholders
accepted by the selected driver. Keep parameter values separate from the
template. Drivers bind the fields of `P` and materialize rows of type `R`.
The executor returns `Result<R[], DatabaseError>`. An empty result set is a
success with zero rows.

## Provider responsibilities

| Contract | Required behavior |
| --- | --- |
| `Connection<P, R>.transaction()` | Return a transaction handle for this connection. It lives until the connection closes. |
| `Connection<P, R>.prepare(sql)` | Return a typed statement. A failed prepare cleans up any partially acquired handle. |
| `Transaction.begin()` | Start a transaction. Failure leaves no active transaction. |
| `PreparedStatement<P, R>.query(parameters)` | Bind the typed values and return detached rows that remain usable after both resources close. |
| `PreparedStatement.close()` | Release the statement once, including after a failed query. |
| `Transaction.commit()` and `rollback()` | Finish the transaction. Rollback after an unsuccessful commit is a best-effort operation. |
| `Connection.close()` | Release the connection or return it to its owner. Discard a connection whose state cannot be established. |

All lifecycle methods return `Result<void, DatabaseError>`. The caller
transfers exclusive use of the connection to `TransactionExecutor.query`
and must neither reuse nor close it afterwards. Statement and connection
cleanup are attempted once each on ordinary result paths. Process termination
and runtime traps are outside this guarantee.

## Failure order

| First failure | Remaining operations |
| --- | --- |
| Begin | Close connection |
| Prepare | Roll back, close connection |
| Query | Close statement, roll back, close connection |
| Statement close | Roll back, close connection |
| Commit | Attempt rollback, close connection |
| Connection close after commit | Return the close error. The transaction already committed. |

The first error retains its provider-defined `operation`, nonzero `code()`
and `message()`. Subsequent cleanup failures are available in execution order
through `cleanupCount()` and `cleanupCode(index)`. An invalid index returns
zero. Providers should identify the failing operation and omit sensitive values
from diagnostics. A commit error can leave the transaction outcome uncertain.
The executor never retries the query.

## Transaction batches

Call `queryBatch(connection, sql, parameters)` with a `P[]` and one SQL
template. A nonempty batch begins once, prepares once, queries each
parameter in order and closes the statement before commit. The returned
`R[]` concatenates the detached rows from each query. An empty parameter
list closes the connection without preparing or starting a transaction.
The executor stops on the first failure, discards partial rows and retains
cleanup errors in order. Limit batch size because all rows are held in memory.

## Validation and availability

Run `moil run bootstrap/fixtures/projects/databaseContracts/Main.moi` with
the self-hosted compiler. Exit status 42 covers binding, detached rows, empty
results, each lifecycle failure and three simultaneous cleanup failures.
The fixture uses no credentials, network, filesystem or database service.
It exercises the portable contracts on the bootstrap VM. Native execution,
external drivers, pooling, streaming cursors and multiple SQL templates
require separate qualification.

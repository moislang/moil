# Agent instructions

## GitHub issue before implementation

Every agent, including a delegated agent, must establish an open GitHub issue for its assigned work before changing implementation, tests, or documentation. This requirement explicitly includes CI pipeline changes, bug fixes, and features, regardless of size. Routine read-only investigation may precede the issue.

1. Search this repository's open and closed GitHub issues using the requested behavior, affected subsystem, and relevant roadmap key. Read the full body, acceptance criteria, comments, linked subissues, and blocking relationships of each plausible match. A title match alone is insufficient.
2. Use the most specific open issue that covers the requested work. If a parent and a matching subissue both exist, work against the subissue and read its parent for context. If only a closed issue correlates, create a new continuation issue or reopen it when the requested work belongs to the same unfinished scope. Do not create a duplicate open issue.
3. For a correlated open issue, add the currently authenticated GitHub user as an assignee without removing other assignees. Confirm the assignment and record the issue URL in the work summary. Each delegated agent must read the issue it will act on, even when the coordinator already read it.
4. If no issue covers the work, create one in this repository before implementation. Use the [Implementation plan template](.github/ISSUE_TEMPLATE/implementation-plan.md) and describe the actual user request in detail: context and current evidence, objective, scope, ordered steps, dependencies, acceptance criteria, validation, and expected evidence. Link an existing parent when applicable. Assign the currently authenticated GitHub user, then read the created issue and verify its URL and assignment.
5. Keep the issue accurate when the scope or acceptance criteria change. Reference the issue in the final work summary, with the completed steps, validation results, and remaining work.

If GitHub cannot be read or written, do read-only investigation and prepare the issue text. Report the exact access failure and wait to create or assign the issue before implementation. Never treat a local draft as a created GitHub issue. Do not assume that the repository's Git author and the authenticated GitHub user are the same account.

## Repository conventions

- Use camelCase for properties, variables, arguments, and method parameters. Follow the compiler architecture rule for functions and methods.
- Never add co-authorship or AI attribution to commits or pull requests. The configured Git user is the sole author.
- Refer to compiler predecessor and toolchain sources through Git repository identities, not relative paths to sibling checkouts. Do not disclose private toolchain details in public issues.
- Use generics whenever possible for every general-purpose method, function, class and interface. Preserve type arguments in analysis, diagnostics and editor features. Keep concrete specializations only where semantics or measured performance require them.

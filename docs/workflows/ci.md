# Documentation and governance CI

The workflow checks the planning structure, local Markdown references and
`make bootstrap-architecture`. The architecture gate validates the ordered
compiler source manifest, package dependency direction and that phase modules
do not print user-facing diagnostics. It does not compile Moislang or prove
phase behavior; bootstrap, fixed-point and target gates remain separate.

## Triggers

- Pull requests and pushes to `main` that change documentation, rules, skills, workflows or validation scripts.
- Manual runs through `workflow_dispatch`.

## Policy

- Do not publish artifacts or deploy.
- Do not access or modify the neighboring checkout.
- Do not install network dependencies to validate Markdown.
- A compiler check enters only once there is a reproducible, versioned way to run it.

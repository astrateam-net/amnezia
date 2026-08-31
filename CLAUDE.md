# Working in this repository

This is a build shop, not a fork. Upstream sources are never committed here —
`apps/<app>/` describes where they come from and how to build them, and
`scripts/build.sh` fetches them at build time.

* **Never vendor or mirror upstream code.** If a build needs a patch, add it as
  an explicit step in the recipe, not by copying files into the repo.
* **Local and CI run the same scripts.** `scripts/build.sh` is the only build
  path; workflows are thin wrappers around it. Fix build problems in the script,
  not in the workflow.
* **Pin everything.** Tools in `mise.toml`, GitHub Actions by commit SHA with a
  `# vX.Y.Z` comment.
* `.upstream/` is a read-only reference clone for reading upstream code,
  `.build/` is the working copy builds run in. Both are gitignored; never build
  from `.upstream/`.
* Release tags match the upstream tag they were built from.
* `mise run lint` (actionlint + shellcheck) must stay clean.

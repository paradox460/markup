# AGENTS.md

Elixir markup libraries: four Hex packages in one repo.

- `core/` is `markup`: the shared document API, plugins, sigil, HEEx, streaming.
- `markup_markdown/` (comrak via `mdex_native`), `markup_djot/` and `markup_carve/` are the languages. The add-ons depend on `../core` by path. Djot and carve include Rust NIFs in `native/`.
- Tooling comes from mise (`mise.toml`). Release tasks are in `mise-tasks/release/`.
- GitHub workflows are generated from `.github/*.pkl`. Run `mise run update-workflows` after changing them, and never edit `.github/workflows/*.yml` by hand.
- Each package has a `CHANGELOG.md`; see `.agents/skills/changelog/SKILL.md`.

## Format and lint

Run these in each package directory you changed. A `core/` change affects every package.

```sh
mix format
mix test --warnings-as-errors
mix docs   # must not warn
```

For a NIF package, also run:

```sh
cargo fmt --manifest-path native/<crate>/Cargo.toml
cargo clippy --manifest-path native/<crate>/Cargo.toml -- -D warnings
```

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org/), with the package as the scope: `fix(carve): …`, `feat(core): …`, `chore: …`.

## Version control

- The repo uses jj, colocated with git. Use `jj` for history, diffs and commits, not `git`.
- Refer to changes by their full change id, not relative revsets like `@-`.
- `main` must have signed commits and can't be force-pushed. jj signs your own commits with GPG.
- Don't push, tag or move `main` unless asked.

## Releasing

Tags are `<package>-v<version>` (core's is `markup-v…`). Only release when asked.

1. Run `mise run release:bump <package> <version>`. Bumping `markup` also widens the add-ons' `markup` requirement.
2. In that package's `CHANGELOG.md`, turn `## [Unreleased]` into the new version's section.
3. Commit and push to `main`, then wait for CI.
4. Run `mise run release <package>`, or `mise run release:all --yes` for every package that isn't on Hex yet. Add `--dry-run` to check everything without publishing.

`release` publishes from the pushed commit, not your working copy. It runs `release:check` first, which fails if the package's CI job failed, the changelog section is missing, or the version is already on Hex. It then tags the commit, waits for the djot/carve NIF builds, creates the GitHub release (only `markup` is marked Latest), and publishes the package and docs to Hex. If it stops partway, run it again on the same revision and it resumes.

Version numbers track each package's own Elixir API, not the engine's. Each package README has a table of engine versions.

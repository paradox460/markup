---
name: changelog
description: Write or update a markup package's CHANGELOG.md (core, markup_markdown, markup_djot, markup_carve) before a release or after user-facing changes. Covers format, gathering changes with jj, and how releases consume the changelog.
---

# Changelog

## Files

Each package keeps its own `CHANGELOG.md` in its directory. Never write a repo-root
changelog.

| Package | Dir | Tag prefix |
| --- | --- | --- |
| `markup` | `core/` | `markup-v` |
| `markup_markdown` | `markup_markdown/` | `markup_markdown-v` |
| `markup_djot` | `markup_djot/` | `markup_djot-v` |
| `markup_carve` | `markup_carve/` | `markup_carve-v` |

## Format

[Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), with an
`## [Unreleased]` section on top.

- Released sections are titled `## [x.y.z] - YYYY-MM-DD`, using the Hex publish date in
  UTC.
- Subsections, in this order: `### Added`, `### Changed`, `### Deprecated`,
  `### Removed`, `### Fixed`, `### Security`. Omit empty ones. Documentation changes
  go under Changed.
- Prefix breaking changes with `**Breaking:**` and list them first within their
  subsection. Before 1.0, a breaking change bumps the minor version.
- Link definitions sit at the end of the file, newest first:

  ```markdown
  [Unreleased]: https://github.com/paradox460/markup/compare/<prefix><newest>...main
  [x.y.z]: https://github.com/paradox460/markup/releases/tag/<prefix>x.y.z
  ```

## Gathering changes

List the package's changes since its last release (full jj change ids, never relative
revsets):

```sh
jj log -r '<prefix><last>..main@origin' --no-graph \
  -T 'change_id.short(8) ++ " " ++ description.first_line() ++ "\n"' -- <dir>
jj show -r <change id>
```

- For an add-on, run the same `jj log` over `core` too, and note core changes that alter
  the add-on's behaviour. A change to its `markup` requirement counts.
- Note engine version changes (comrak / `mdex_native`, jotdown, `carve-lang`), and keep
  them consistent with the version table in that package's `README.md`.

## Writing entries

- One sentence per entry describing the user-facing effect, in present tense.
- Name public modules and functions in backticks (`Markup.to_html/2`). ExDoc autolinks
  them, so they must exist and be public; hidden (`@moduledoc false`) or missing names
  make `mix docs` warn. Use plain text for those.
- Leave out internal refactors, test-only changes, CI and release tooling.

## Release flow

1. At `mise run release:bump <pkg> <version>`, rename `## [Unreleased]` to
   `## [<version>] - <release date>`, add a fresh empty `## [Unreleased]` above it, and
   update the `[Unreleased]` link and add the `[<version>]` link.
2. `mise run release:check <pkg>` fails when the changelog at the release revision has
   no `## [<version>]` section (`--dry-run` only warns).
3. `mise run release <pkg>` uses that section's body as the GitHub release notes.
   `markup` releases are marked Latest; add-on releases never are.
4. The changelog ships in the Hex package and on HexDocs (`changelog.html`), and the
   package's Hex page links to it at the release tag.

## Verify

```sh
cd <dir> && mix docs
```

It must finish without warnings.

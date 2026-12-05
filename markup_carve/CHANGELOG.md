# Changelog

All notable changes to `markup_carve` are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and `markup_carve` adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.1] - 2026-12-05

### Changed

- Documented that captions have no separate figure node: captioned images are
  `Markup.Carve.Paragraph` with `role: "image"`, and `doc[:paragraph]` also returns
  caption text.

### Fixed

- Syntax-highlighted code blocks with a caption no longer drop the caption; they render
  inside `<figure>` with a `<figcaption>`.
- The default sanitize options keep the markup carve-rs 0.2 generates: figures,
  admonitions, `tfoot`, and the `#id`/`.class` of block attribute lines.

## [0.1.0] - 2026-12-05

### Added

- Initial release.
- Carve 0.2 via `carve-lang` 0.2.0 in a precompiled NIF.
- Outputs `:html`, `:markdown`, `:plain_text`, `:ansi` and `:carve`.
- Restriction profiles, raw HTML control, the standard extensions and the linter.
- Syntax highlighting with the built-in syntect engine or optional Lumis, and code
  block decorators.

[Unreleased]: https://github.com/paradox460/markup/compare/markup_carve-v0.1.1...main
[0.1.1]: https://github.com/paradox460/markup/releases/tag/markup_carve-v0.1.1
[0.1.0]: https://github.com/paradox460/markup/releases/tag/markup_carve-v0.1.0

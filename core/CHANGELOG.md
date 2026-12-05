# Changelog

All notable changes to `markup` are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and `markup` adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-05

### Added

- Initial release.
- `Markup` entry points: `Markup.parse_document/2`, `Markup.to_html/2`,
  `Markup.convert/3`, `Markup.safe_html/2`, `Markup.stream/2` and `Markup.to_heex/2`.
- `Markup.Document` node tree with `Access` and `Enumerable` support and the plugin
  pipeline.
- `Markup.Node` structs and language-neutral node kinds.
- `Markup.Sanitize` ammonia option schema.
- The `Markup.Language` behaviour for adding languages.
- The `~MU` sigil (`Markup.Sigil`) and HEEx rendering.

[Unreleased]: https://github.com/paradox460/markup/compare/markup-v0.1.0...main
[0.1.0]: https://github.com/paradox460/markup/releases/tag/markup-v0.1.0

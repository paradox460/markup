# Changelog

All notable changes to `markup_djot` are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and `markup_djot` adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-05

### Added

- Initial release.
- Djot parsing and HTML rendering with jotdown 0.10.0 in a precompiled NIF.
- Syntax highlighting with the built-in syntect engine or Lumis, and code block
  decorators (`theme`, `pre_class`, `highlight_lines` and more) as block attributes.
- Sanitize defaults that keep djot's section, footnote, task-list and alignment markup
  (`Markup.Djot.default_sanitize_options/0`).
- HEEx tags, expressions and `{=heex}` raw blocks in HEEx templates.
- Streaming, with each heading's section streamed as its own block.

[Unreleased]: https://github.com/paradox460/markup/compare/markup_djot-v0.1.0...main
[0.1.0]: https://github.com/paradox460/markup/releases/tag/markup_djot-v0.1.0

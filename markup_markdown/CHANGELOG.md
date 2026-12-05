# Changelog

All notable changes to `markup_markdown` are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and `markup_markdown` adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-05

### Added

- Initial release.
- CommonMark and GitHub Flavored Markdown, parsed and rendered by comrak 1.3.0 through
  `mdex_native` 0.3.6.
- Outputs `:html`, `:xml` (CommonMark XML) and `:markdown` (CommonMark).
- comrak's `:extension`, `:parse` and `:render` options, with MDEx's names and defaults.
- Syntax highlighting with Lumis or syntect, chosen in the `:mdex_native` config.
- Sanitize defaults from MDEx's allowlists (`Markup.Markdown.default_sanitize_options/0`).
- HEEx rendering, which turns on comrak's `phoenix_heex` extension.

[Unreleased]: https://github.com/paradox460/markup/compare/markup_markdown-v0.1.0...main
[0.1.0]: https://github.com/paradox460/markup/releases/tag/markup_markdown-v0.1.0

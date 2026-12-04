# markup_djot NIF

The native side of `markup_djot`: a Rust NIF, loaded through
[RustlerPrecompiled](https://hex.pm/packages/rustler_precompiled) by
`Markup.Djot.Native`. It wraps [jotdown](https://crates.io/crates/jotdown),
[ammonia](https://crates.io/crates/ammonia) and
[syntect](https://crates.io/crates/syntect).

| NIF | Does |
| --- | --- |
| `parse/1` | Parses Djot into `Markup.Djot.*` node structs |
| `source_to_html/2` | Renders source straight to HTML (the fast path) |
| `nodes_to_html/2` | Renders a node tree to HTML |
| `safe_html/3` | Sanitizes and/or escapes HTML |
| `syntect_highlight/3`, `syntect_themes/0` | Highlights code with syntect, lists its themes |

`src/ast.rs` mirrors the node structs in `lib/markup/djot/nodes.ex`, so field names
have to match exactly; change both together. `src/sanitize.rs` and `src/highlight.rs`
are byte-identical to the copies in `markup_carve`.

Dev and test always build the crate from source, and so does `MARKUP_DJOT_BUILD=1`.
Otherwise a precompiled binary comes from the GitHub release tagged
`markup_djot-v<version>`.

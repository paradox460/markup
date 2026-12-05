// Test builds leave out the NIF glue (`#[nif]`, `rustler::init!`). It calls the BEAM's
// `enif_*` functions, which exist only once the VM loads the library, so a test binary
// that kept them would fail to link or start. The NIF functions are unused there.
#![cfg_attr(test, allow(dead_code))]

#[macro_use]
extern crate rustler;

mod engine;
mod highlight;
mod options;
mod sanitize;

use std::collections::{BTreeMap, BTreeSet};

use carve::api::{self, EncodeOptions, Tree};
use serde_json::Value;

use crate::engine::{NifError, engine, error, isolated};
use crate::highlight::SyntectOptions;
use crate::options::{CarveOptionsEx, LintOptionsEx, TargetEx};
use crate::sanitize::SanitizeOptions;

// `Result<T, NifError>` returns encode as `{:ok, t} | {:error, {kind, message}}`;
// `Result<T, String>` as `{:ok, t} | {:error, message}`.

#[derive(NifStruct)]
#[module = "Markup.Carve.LintWarning"]
struct LintWarningEx {
    line: Option<usize>,
    column: Option<usize>,
    rule: String,
    severity: String,
    message: String,
    start_offset: Option<usize>,
    end_offset: Option<usize>,
}

/// Parses `source` and returns the tree JSON: the document's children, and
/// the extension declarations the host made (`extensions`), which the tree
/// path hands back.
#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn parse(source: &str, options: CarveOptionsEx) -> Result<String, NifError> {
    isolated(|| {
        let host = options::host(&options.extensions)?;
        let o = options::options(&options);
        let tree = host.carve.parse(source, &o).map_err(engine)?;
        let mut encode = EncodeOptions::default();
        encode.positions = options.positions;
        Ok(api::encode_tree_with(&tree, encode))
    })
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn render_source(
    source: &str,
    target: TargetEx,
    options: CarveOptionsEx,
) -> Result<String, NifError> {
    isolated(|| {
        let host = options::host(&options.extensions)?;
        let o = options::options(&options);
        match target {
            TargetEx::Html => host.carve.render(source, &o).map_err(engine),
            TargetEx::Carve => host
                .carve
                .format(source, &options::write_options(&options, &o))
                .map_err(engine),
            _ => {
                let tree = host.carve.parse(source, &o).map_err(engine)?;
                write(&host.carve, target, &tree, &options, &o)
            }
        }
    })
}

/// Renders a tree. `json` is a document whose root carries no `extensions`
/// list; the declarations of its qualified extension nodes are rebuilt from
/// the nodes, so an edited tree still reads.
#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn render_json(json: &str, target: TargetEx, options: CarveOptionsEx) -> Result<String, NifError> {
    isolated(|| {
        let host = options::host(&options.extensions)?;
        let o = options::options(&options);
        let tree = decode(json)?;
        match target {
            TargetEx::Html => host.carve.render_tree(&tree, &o).map_err(engine),
            _ => write(&host.carve, target, &tree, &options, &o),
        }
    })
}

fn decode(json: &str) -> Result<Tree, NifError> {
    let invalid = |e: serde_json::Error| error(engine::ErrorKind::InvalidAst, e);
    let mut root: Value = serde_json::from_str(json).map_err(invalid)?;
    let declarations = declarations(&root);
    if !declarations.is_empty()
        && let Some(map) = root.as_object_mut()
    {
        map.insert("extensions".into(), Value::Array(declarations));
    }
    api::decode_tree(&root.to_string()).map_err(engine)
}

/// One declaration per qualified extension name in the tree: its version and
/// the union of the slots its nodes use.
fn declarations(root: &Value) -> Vec<Value> {
    let mut found: BTreeMap<String, (Value, BTreeSet<String>)> = BTreeMap::new();
    let mut pending = vec![root];
    while let Some(value) = pending.pop() {
        match value {
            Value::Object(map) => {
                if matches!(
                    map.get("type").and_then(Value::as_str),
                    Some("block_extension" | "inline_extension")
                ) && let Some(name) = map.get("name").and_then(Value::as_str)
                    && name.contains('.')
                {
                    let entry = found.entry(name.to_string()).or_insert_with(|| {
                        (
                            map.get("version").cloned().unwrap_or(Value::Null),
                            BTreeSet::new(),
                        )
                    });
                    if let Some(slots) = map.get("slots").and_then(Value::as_object) {
                        entry.1.extend(slots.keys().cloned());
                    }
                }
                pending.extend(map.values());
            }
            Value::Array(items) => pending.extend(items),
            _ => {}
        }
    }
    found
        .into_iter()
        .map(|(name, (version, slots))| {
            serde_json::json!({"name": name, "version": version, "required": false, "slots": slots})
        })
        .collect()
}

fn write(
    carve: &api::Carve,
    target: TargetEx,
    tree: &Tree,
    spec: &CarveOptionsEx,
    o: &api::Options,
) -> Result<String, NifError> {
    let w = options::write_options(spec, o);
    match target {
        TargetEx::Carve => carve.write(tree, &w).map_err(engine),
        _ => carve
            .write_to(target.writer(), tree, &w)
            .map(|written| written.output)
            .map_err(engine),
    }
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn lint(
    source: &str,
    options: CarveOptionsEx,
    lint_options: LintOptionsEx,
) -> Result<Vec<LintWarningEx>, NifError> {
    isolated(|| {
        let host = options::host(&options.extensions)?;
        let o = options::lint_options(&options, &lint_options, &host.names);
        let entries = api::lint(source, &o).map_err(engine)?;
        Ok(entries
            .into_iter()
            .map(|e| {
                let start = e.range.as_ref().map(|r| r.start_offset);
                let position = start.and_then(|offset| api::position_of(source, offset).ok());
                LintWarningEx {
                    line: position.as_ref().map(|p| p.line),
                    column: position.as_ref().map(|p| p.column),
                    rule: e.code,
                    severity: e.severity,
                    message: e.message,
                    start_offset: start,
                    end_offset: e.range.map(|r| r.end_offset),
                }
            })
            .collect())
    })
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn safe_html(
    html: &str,
    sanitize: Option<SanitizeOptions>,
    escape: bool,
) -> Result<String, String> {
    let html = match &sanitize {
        Some(s) => sanitize::clean(html, s)?,
        None => html.to_string(),
    };
    Ok(if escape {
        sanitize::escape_html(&html)
    } else {
        html
    })
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn syntect_highlight(
    source: &str,
    language: &str,
    options: SyntectOptions,
) -> Result<String, String> {
    highlight::highlight(source, language, &options)
}

#[cfg_attr(not(test), nif)]
fn syntect_themes() -> Vec<String> {
    highlight::theme_names()
}

#[cfg(not(test))]
rustler::init!("Elixir.Markup.Carve.Native");

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;

    #[test]
    fn declarations_cover_qualified_extension_nodes_at_any_depth() {
        let root = json!({
            "type": "document",
            "children": [
                {"type": "block_extension", "name": "acme.box", "version": "1", "slots": {"body": []}},
                {"type": "paragraph", "children": [
                    {"type": "inline_extension", "name": "acme.box", "version": "2", "slots": {"title": []}},
                    {"type": "inline_extension", "name": "local", "slots": {"x": []}}
                ]},
                {"type": "text", "name": "acme.not_an_extension"}
            ]
        });
        let found = declarations(&root);
        assert_eq!(found.len(), 1, "{found:?}");
        let d = &found[0];
        assert_eq!(d["name"], "acme.box");
        assert_eq!(d["slots"], json!(["body", "title"]));
        assert_eq!(d["required"], false);
        assert!(d["version"] == "1" || d["version"] == "2", "{d}");
    }

    #[test]
    fn invalid_json_is_an_invalid_ast_error() {
        assert!(matches!(
            decode("{"),
            Err((engine::ErrorKind::InvalidAst, _))
        ));
    }
}

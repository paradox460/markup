// Test builds leave out the NIF glue (`#[nif]`, `rustler::init!`). It calls the BEAM's
// `enif_*` functions, which exist only once the VM loads the library, so a test binary
// that kept them would fail to link or start. The NIF functions are unused there.
#![cfg_attr(test, allow(dead_code))]

#[macro_use]
extern crate rustler;

mod ast;
mod events;
mod highlight;
mod render;
mod sanitize;

use rustler::Term;

use crate::ast::Node;
use crate::highlight::SyntectOptions;
use crate::render::RenderOptions;
use crate::sanitize::SanitizeOptions;

// `Result<T, String>` returns encode as `{:ok, t} | {:error, message}`.

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn parse(source: &str) -> Vec<Node> {
    events::nodes_from_events(jotdown::Parser::new(source))
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn source_to_html(source: &str, options: RenderOptions) -> Result<String, String> {
    render::render(jotdown::Parser::new(source), &options)
}

#[cfg_attr(not(test), nif(schedule = "DirtyCpu"))]
fn nodes_to_html(nodes: Term, options: RenderOptions) -> Result<String, String> {
    let nodes: Vec<Node> = nodes
        .decode()
        .map_err(|_| "invalid djot node".to_string())?;
    render::render(events::events_from_nodes(&nodes).into_iter(), &options)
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
rustler::init!("Elixir.Markup.Djot.Native");

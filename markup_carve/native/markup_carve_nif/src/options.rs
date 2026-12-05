//! Options decoded from Elixir and their conversion into a carve-rs host and
//! `carve::api::Options`.

use std::collections::{BTreeMap, BTreeSet};

use carve::api::extensions::{
    self as x, AutolinkOptions, CitationMode, CitationsOptions, CodeGroupMode, CodeGroupOptions,
    ColorSwatchOptions, ContentMode, CrossrefStyle, ExternalLinksOptions, FencedRenderOptions,
    HeadingNumbersOptions, HeadingPermalinksOptions, HeadingReferenceOptions, IndexOptions,
    LinkPolicyOptions, ListType, MathBlockOptions, Position, PresetOptions, SmartQuotesOptions,
    SwatchPosition, SwatchShape, TableOfContentsOptions, Tag, WikilinksOptions,
};
use carve::api::{
    Carve, HeadingIds, LintOptions, Mode, Options, Profile, Social, SoftBreak, WriteOptions,
};

use crate::engine::{NifError, engine, invalid_option};

#[derive(NifUnitEnum, Clone, Copy)]
pub enum ModeEx {
    Interactive,
    Static,
}

#[derive(NifUnitEnum, Clone, Copy)]
pub enum ProfileEx {
    Full,
    Article,
    Comment,
    Minimal,
}

#[derive(NifUnitEnum, Clone, Copy)]
pub enum HeadingIdsEx {
    Off,
    KeepCase,
    Lower,
    Ascii,
    AsciiStrict,
    AsciiLower,
    AsciiStrictLower,
}

#[derive(NifUnitEnum, Clone, Copy)]
pub enum SoftBreakEx {
    Newline,
    Space,
    Br,
}

#[derive(NifUnitEnum, Clone, Copy)]
pub enum TargetEx {
    Html,
    Markdown,
    PlainText,
    Ansi,
    Carve,
}

impl TargetEx {
    /// The carve-rs writer target of a non-HTML output.
    pub fn writer(self) -> &'static str {
        match self {
            TargetEx::Html => "html",
            TargetEx::Markdown => "markdown",
            TargetEx::PlainText => "plain",
            TargetEx::Ansi => "ansi",
            TargetEx::Carve => "carve",
        }
    }
}

#[derive(NifUntaggedEnum, Clone)]
pub enum OptValue {
    Bool(bool),
    Int(i64),
    Str(String),
    Strs(Vec<String>),
    Ints(Vec<i64>),
}

pub type ExtensionSpec = (String, Vec<(String, OptValue)>);

#[derive(NifMap)]
pub struct CarveOptionsEx {
    pub extensions: Vec<ExtensionSpec>,
    pub positions: bool,
    pub heading_ids: HeadingIdsEx,
    pub raw_html: bool,
    pub profile: ProfileEx,
    pub mode: ModeEx,
    pub sections: bool,
    pub source_lines: bool,
    pub mention_url: Option<String>,
    pub tag_url: Option<String>,
    pub symbols: Vec<(String, String)>,
    pub smart_typography: bool,
    pub soft_break: SoftBreakEx,
    pub heading_shift: u8,
    pub align_tables: bool,
}

#[derive(NifMap)]
pub struct LintOptionsEx {
    pub rules: Vec<(String, String)>,
    pub platforms: Vec<String>,
    pub upgrade: bool,
}

impl From<ModeEx> for Mode {
    fn from(mode: ModeEx) -> Self {
        match mode {
            ModeEx::Interactive => Mode::Interactive,
            ModeEx::Static => Mode::Static,
        }
    }
}

impl From<ProfileEx> for Profile {
    fn from(profile: ProfileEx) -> Self {
        match profile {
            ProfileEx::Full => Profile::Full,
            ProfileEx::Article => Profile::Article,
            ProfileEx::Comment => Profile::Comment,
            ProfileEx::Minimal => Profile::Minimal,
        }
    }
}

impl From<HeadingIdsEx> for HeadingIds {
    fn from(ids: HeadingIdsEx) -> Self {
        match ids {
            HeadingIdsEx::Off => HeadingIds::Off,
            HeadingIdsEx::KeepCase => HeadingIds::KeepCase,
            HeadingIdsEx::Lower => HeadingIds::Lower,
            HeadingIdsEx::Ascii => HeadingIds::Ascii,
            HeadingIdsEx::AsciiStrict => HeadingIds::AsciiStrict,
            HeadingIdsEx::AsciiLower => HeadingIds::AsciiLower,
            HeadingIdsEx::AsciiStrictLower => HeadingIds::AsciiStrictLower,
        }
    }
}

impl From<SoftBreakEx> for SoftBreak {
    fn from(soft: SoftBreakEx) -> Self {
        match soft {
            SoftBreakEx::Newline => SoftBreak::Newline,
            SoftBreakEx::Space => SoftBreak::Space,
            SoftBreakEx::Br => SoftBreak::Br,
        }
    }
}

/// An option value's conversion into an extension option field type.
trait FromOpt: Sized {
    fn from_opt(value: &OptValue) -> Option<Self>;
}

impl FromOpt for String {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Str(s) => Some(s.clone()),
            _ => None,
        }
    }
}

impl FromOpt for bool {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Bool(b) => Some(*b),
            _ => None,
        }
    }
}

impl FromOpt for u8 {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Int(i) => u8::try_from(*i).ok(),
            _ => None,
        }
    }
}

impl FromOpt for usize {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Int(i) => usize::try_from(*i).ok(),
            _ => None,
        }
    }
}

impl FromOpt for Vec<String> {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Strs(v) => Some(v.clone()),
            // An empty Elixir list decodes as the first list variant.
            OptValue::Ints(v) if v.is_empty() => Some(Vec::new()),
            _ => None,
        }
    }
}

impl FromOpt for Vec<u8> {
    fn from_opt(value: &OptValue) -> Option<Self> {
        match value {
            OptValue::Ints(v) => v.iter().map(|i| u8::try_from(*i).ok()).collect(),
            OptValue::Strs(v) if v.is_empty() => Some(Vec::new()),
            _ => None,
        }
    }
}

impl<T: FromOpt> FromOpt for Option<T> {
    fn from_opt(value: &OptValue) -> Option<Self> {
        T::from_opt(value).map(Some)
    }
}

/// One extension's option list, looked up by key.
struct Opts<'a> {
    extension: &'a str,
    pairs: &'a [(String, OptValue)],
}

impl Opts<'_> {
    fn check_keys(&self, accepted: &[&str]) -> Result<(), NifError> {
        match self
            .pairs
            .iter()
            .find(|(k, _)| !accepted.contains(&k.as_str()))
        {
            Some((key, _)) if accepted.is_empty() => Err(invalid_option(format!(
                "extension {:?} takes no options (got {key:?})",
                self.extension
            ))),
            Some((key, _)) => Err(invalid_option(format!(
                "unknown option {key:?} for extension {:?} (accepted: {})",
                self.extension,
                accepted.join(", ")
            ))),
            None => Ok(()),
        }
    }

    fn raw(&self, key: &str) -> Option<&OptValue> {
        self.pairs
            .iter()
            .rev()
            .find(|(k, _)| k == key)
            .map(|(_, v)| v)
    }

    fn get<T: FromOpt>(&self, key: &str) -> Result<Option<T>, NifError> {
        self.raw(key)
            .map(|value| {
                T::from_opt(value).ok_or_else(|| {
                    invalid_option(format!(
                        "option {key:?} for extension {:?} has the wrong type",
                        self.extension
                    ))
                })
            })
            .transpose()
    }

    fn set<T: FromOpt>(&self, key: &str, field: &mut T) -> Result<(), NifError> {
        if let Some(value) = self.get(key)? {
            *field = value;
        }
        Ok(())
    }

    fn enum_value<T: Copy>(&self, key: &str, values: &[(&str, T)]) -> Result<Option<T>, NifError> {
        let Some(value) = self.get::<String>(key)? else {
            return Ok(None);
        };
        values
            .iter()
            .find(|(name, _)| *name == value)
            .map(|(_, v)| Some(*v))
            .ok_or_else(|| {
                invalid_option(format!(
                    "unknown value {value:?} for option {key:?} of extension {:?} (accepted: {})",
                    self.extension,
                    values
                        .iter()
                        .map(|(n, _)| *n)
                        .collect::<Vec<_>>()
                        .join(", ")
                ))
            })
    }

    fn set_enum<T: Copy>(
        &self,
        key: &str,
        field: &mut T,
        values: &[(&str, T)],
    ) -> Result<(), NifError> {
        if let Some(v) = self.enum_value(key, values)? {
            *field = v;
        }
        Ok(())
    }
}

/// A carve-rs host with the extensions of a spec registered, and the standard
/// names of what they declare (for lint).
pub struct Host {
    pub carve: Carve,
    pub names: Vec<String>,
}

const TAGS: &[(&str, Tag)] = &[("pre", Tag::Pre), ("div", Tag::Div)];

/// Builds a host with the extensions of `spec`, in order. Names arrive in
/// Elixir (snake_case) spelling.
pub fn host(spec: &[ExtensionSpec]) -> Result<Host, NifError> {
    let mut host = Host {
        carve: Carve::new(),
        names: Vec::new(),
    };
    for (name, pairs) in spec {
        add_extension(&mut host, name, pairs)?;
    }
    Ok(host)
}

fn register(host: &mut Host, bundle: x::Bundle) -> Result<(), NifError> {
    host.names
        .extend(bundle.extensions.iter().map(|e| e.declaration.name.clone()));
    host.carve.register(bundle).map_err(engine)
}

fn standard(host: &mut Host, names: &[&str]) -> Result<(), NifError> {
    for name in names {
        host.carve.enable_standard(name, true).map_err(engine)?;
        host.names.push((*name).to_string());
    }
    Ok(())
}

fn preset(o: &Opts<'_>) -> Result<PresetOptions, NifError> {
    o.check_keys(&[
        "css_class",
        "tag",
        "wrap_in_figure",
        "figure_class",
        "label",
    ])?;
    let mut opts = PresetOptions::default();
    o.set("css_class", &mut opts.css_class)?;
    o.set("wrap_in_figure", &mut opts.wrap_in_figure)?;
    o.set("figure_class", &mut opts.figure_class)?;
    o.set("label", &mut opts.label)?;
    if let Some(tag) = o.enum_value("tag", TAGS)? {
        opts.tag = Some(tag);
    }
    Ok(opts)
}

fn add_extension(host: &mut Host, key: &str, pairs: &[(String, OptValue)]) -> Result<(), NifError> {
    let o = Opts {
        extension: key,
        pairs,
    };
    macro_rules! configured {
        ($ty:ty, $factory:path, [$($field:ident),* $(,)?]) => {{
            o.check_keys(&[$(stringify!($field)),*])?;
            #[allow(unused_mut)]
            let mut opts = <$ty>::default();
            $(o.set(stringify!($field), &mut opts.$field)?;)*
            register(host, $factory(opts))
        }};
    }
    macro_rules! plain {
        ($factory:expr) => {{
            o.check_keys(&[])?;
            register(host, $factory)
        }};
    }
    match key {
        "autolink" => configured!(AutolinkOptions, x::autolink, [allowed_schemes]),
        "citations" => {
            o.check_keys(&["mode"])?;
            let mut opts = CitationsOptions::default();
            o.set_enum(
                "mode",
                &mut opts.mode,
                &[
                    ("numbered", CitationMode::Numbered),
                    ("author-date", CitationMode::AuthorDate),
                ],
            )?;
            register(host, x::citations(opts))
        }
        "code_callouts" => plain!(x::code_callouts()),
        "code_group" => {
            o.check_keys(&[
                "mode",
                "wrapper_class",
                "panel_class",
                "label_class",
                "radio_class",
                "id_prefix",
                "group_label",
            ])?;
            let mut opts = CodeGroupOptions::default();
            o.set_enum(
                "mode",
                &mut opts.mode,
                &[("css", CodeGroupMode::Css), ("aria", CodeGroupMode::Aria)],
            )?;
            o.set("wrapper_class", &mut opts.wrapper_class)?;
            o.set("panel_class", &mut opts.panel_class)?;
            o.set("label_class", &mut opts.label_class)?;
            o.set("radio_class", &mut opts.radio_class)?;
            o.set("id_prefix", &mut opts.id_prefix)?;
            o.set("group_label", &mut opts.group_label)?;
            register(host, x::code_group(opts))
        }
        "color_swatch" => {
            o.check_keys(&["position", "shape", "tint", "reveal"])?;
            let mut opts = ColorSwatchOptions::default();
            o.set_enum(
                "position",
                &mut opts.position,
                &[
                    ("before", SwatchPosition::Before),
                    ("after", SwatchPosition::After),
                    ("none", SwatchPosition::None),
                ],
            )?;
            o.set_enum(
                "shape",
                &mut opts.shape,
                &[
                    ("square", SwatchShape::Square),
                    ("round", SwatchShape::Round),
                    ("ring", SwatchShape::Ring),
                ],
            )?;
            o.set("tint", &mut opts.tint)?;
            o.set("reveal", &mut opts.reveal)?;
            register(host, x::color_swatch(opts))
        }
        "details" => plain!(x::details()),
        "external_links" => configured!(
            ExternalLinksOptions,
            x::external_links,
            [target, rel, nofollow]
        ),
        "fenced_render" => {
            o.check_keys(&[
                "languages",
                "css_class",
                "tag",
                "content_mode",
                "wrap_in_figure",
                "figure_class",
                "label",
            ])?;
            let mut opts = FencedRenderOptions::default();
            o.set("languages", &mut opts.language)?;
            o.set("css_class", &mut opts.css_class)?;
            o.set("wrap_in_figure", &mut opts.wrap_in_figure)?;
            o.set("figure_class", &mut opts.figure_class)?;
            o.set("label", &mut opts.label)?;
            if let Some(tag) = o.enum_value("tag", TAGS)? {
                opts.tag = Some(tag);
            }
            o.set_enum(
                "content_mode",
                &mut opts.content_mode,
                &[("text", ContentMode::Text), ("json", ContentMode::Json)],
            )?;
            let bundle = x::fenced_render(opts).map_err(engine)?;
            register(host, bundle)
        }
        "fenced_render_abc" => register(host, x::abc(preset(&o)?)),
        "fenced_render_chart" => register(host, x::chart(preset(&o)?)),
        "fenced_render_d2" => register(host, x::d2(preset(&o)?)),
        "fenced_render_graphviz" => register(host, x::graphviz(preset(&o)?)),
        "fenced_render_mermaid" => register(host, x::mermaid(preset(&o)?)),
        "fenced_render_plantuml" => register(host, x::plantuml(preset(&o)?)),
        "fenced_render_vega_lite" => register(host, x::vega_lite(preset(&o)?)),
        "fenced_render_wavedrom" => register(host, x::wavedrom(preset(&o)?)),
        "glossary" => plain!(x::glossary()),
        "heading_numbers" => {
            o.check_keys(&["min_level", "label", "crossref"])?;
            let mut opts = HeadingNumbersOptions::default();
            o.set("min_level", &mut opts.min_level)?;
            o.set("label", &mut opts.label)?;
            o.set_enum(
                "crossref",
                &mut opts.crossref,
                &[
                    ("number", CrossrefStyle::Number),
                    ("number-title", CrossrefStyle::NumberTitle),
                    ("title", CrossrefStyle::Title),
                ],
            )?;
            register(host, x::heading_numbers(opts))
        }
        "heading_permalinks" => configured!(
            HeadingPermalinksOptions,
            x::heading_permalinks,
            [
                symbol,
                css_class,
                aria_label,
                levels,
                prepend,
                show_on_hover,
                copy_to_clipboard,
                lowercase_ids
            ]
        ),
        "heading_reference" => {
            configured!(HeadingReferenceOptions, x::heading_reference, [css_class])
        }
        "img_fence" => {
            o.check_keys(&[])?;
            standard(host, &["carve.imgFence.img", "carve.imgFence.image"])
        }
        "index" => configured!(IndexOptions, x::index, [backref_label]),
        "inline_footnotes_to_parentheses" => plain!(x::inline_footnotes_to_parentheses()),
        "link_policy" => configured!(
            LinkPolicyOptions,
            x::link_policy,
            [
                allowed_schemes,
                denied_schemes,
                allowed_domains,
                denied_domains,
                allow_external,
                allow_internal,
                rel,
                base_host
            ]
        ),
        "list_table" => plain!(x::list_table()),
        "math_block" => configured!(MathBlockOptions, x::math_block, [language]),
        "semantic_span" => plain!(x::semantic_span()),
        "smart_quotes" => {
            o.check_keys(&[
                "locale",
                "open_double_quote",
                "close_double_quote",
                "open_single_quote",
                "close_single_quote",
            ])?;
            let mut opts = SmartQuotesOptions::default();
            o.set("locale", &mut opts.locale)?;
            o.set("open_double_quote", &mut opts.open_double_quote)?;
            o.set("close_double_quote", &mut opts.close_double_quote)?;
            o.set("open_single_quote", &mut opts.open_single_quote)?;
            o.set("close_single_quote", &mut opts.close_single_quote)?;
            register(host, x::smart_quotes(&opts))
        }
        "spoiler" => plain!(x::spoiler()),
        "tab_normalize" => {
            o.check_keys(&["width"])?;
            let width = o.get::<usize>("width")?.unwrap_or(2);
            let bundle = x::tab_normalize(width).map_err(engine)?;
            register(host, bundle)
        }
        "table_of_contents" => {
            o.check_keys(&[
                "min_level",
                "max_level",
                "list_type",
                "css_class",
                "position",
                "collapsible",
                "summary",
                "open",
            ])?;
            let mut opts = TableOfContentsOptions::default();
            o.set("min_level", &mut opts.min_level)?;
            o.set("max_level", &mut opts.max_level)?;
            o.set("css_class", &mut opts.css_class)?;
            o.set("collapsible", &mut opts.collapsible)?;
            o.set("summary", &mut opts.summary)?;
            o.set("open", &mut opts.open)?;
            o.set_enum(
                "list_type",
                &mut opts.list_type,
                &[("ul", ListType::Ul), ("ol", ListType::Ol)],
            )?;
            o.set_enum(
                "position",
                &mut opts.position,
                &[("top", Position::Top), ("bottom", Position::Bottom)],
            )?;
            register(host, x::table_of_contents(opts))
        }
        "tabs" => {
            o.check_keys(&["mode"])?;
            let mode = o.get::<String>("mode")?.unwrap_or_else(|| "css".into());
            host.carve
                .enable_standard_tabs_renderer(&mode)
                .map_err(engine)?;
            host.names.extend(["carve.tabs".into(), "carve.tab".into()]);
            Ok(())
        }
        "toc_placement" => plain!(x::toc_placement()),
        "wikilinks" => configured!(WikilinksOptions, x::wikilinks, [css_class, new_window]),
        _ => Err(invalid_option(format!("unknown carve extension: {key}"))),
    }
}

/// `carve::api::Options` for `spec`.
pub fn options(spec: &CarveOptionsEx) -> Options {
    let mut o = Options::default();
    o.heading_ids = spec.heading_ids.into();
    o.mode = spec.mode.into();
    o.profile = spec.profile.into();
    o.raw_html = spec.raw_html;
    o.sections = spec.sections;
    o.source_lines = spec.source_lines;
    o.smart_typography = spec.smart_typography;
    o.soft_break = spec.soft_break.into();
    o.heading_shift = spec.heading_shift;
    o.symbols = spec.symbols.iter().cloned().collect::<BTreeMap<_, _>>();
    if spec.mention_url.is_some() || spec.tag_url.is_some() {
        let mut social = Social::default();
        social.mention_url.clone_from(&spec.mention_url);
        social.tag_url.clone_from(&spec.tag_url);
        o.social = Some(social);
    }
    o
}

/// The writer options for non-HTML outputs.
pub fn write_options(spec: &CarveOptionsEx, render: &Options) -> WriteOptions {
    let mut w = WriteOptions::default();
    w.render = render.clone();
    w.align_tables = spec.align_tables;
    w
}

/// Lint options: the rules and platforms given, and the heading ids, raw HTML
/// policy and standard extensions of the render options.
pub fn lint_options(spec: &CarveOptionsEx, lint: &LintOptionsEx, names: &[String]) -> LintOptions {
    let mut o = LintOptions::default();
    o.heading_ids = spec.heading_ids.into();
    o.raw_html = spec.raw_html;
    o.rules = lint.rules.iter().cloned().collect();
    o.platforms.clone_from(&lint.platforms);
    o.upgrade = lint.upgrade;
    let mut seen = BTreeSet::new();
    o.extensions = names
        .iter()
        .filter(|n| seen.insert(n.as_str()))
        .cloned()
        .collect();
    o
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::engine::ErrorKind;

    fn ext(name: &str, pairs: Vec<(&str, OptValue)>) -> ExtensionSpec {
        let pairs = pairs.into_iter().map(|(k, v)| (k.to_string(), v)).collect();
        (name.to_string(), pairs)
    }

    fn str(s: &str) -> OptValue {
        OptValue::Str(s.to_string())
    }

    /// The message of an invalid-option error from building a host.
    fn host_error(spec: Vec<ExtensionSpec>) -> String {
        match host(&spec) {
            Err((ErrorKind::InvalidOption, message)) => message,
            Err((kind, message)) => panic!("expected InvalidOption, got {kind:?}: {message}"),
            Ok(_) => panic!("expected an error"),
        }
    }

    fn render(spec: Vec<ExtensionSpec>, source: &str) -> String {
        let host = host(&spec).unwrap_or_else(|(_, m)| panic!("{m}"));
        host.carve.render(source, &Options::default()).unwrap()
    }

    #[test]
    fn unknown_extension_is_rejected() {
        assert_eq!(
            host_error(vec![ext("nope", vec![])]),
            "unknown carve extension: nope"
        );
    }

    #[test]
    fn unknown_keys_are_rejected() {
        assert_eq!(
            host_error(vec![ext("details", vec![("x", OptValue::Bool(true))])]),
            r#"extension "details" takes no options (got "x")"#
        );
        assert_eq!(
            host_error(vec![ext("index", vec![("x", OptValue::Bool(true))])]),
            r#"unknown option "x" for extension "index" (accepted: backref_label)"#
        );
    }

    #[test]
    fn wrong_value_types_are_rejected() {
        let wrong = r#"option "symbol" for extension "heading_permalinks" has the wrong type"#;
        let spec = ext("heading_permalinks", vec![("symbol", OptValue::Int(1))]);
        assert_eq!(host_error(vec![spec]), wrong);

        // An Elixir integer outside the field's range is a type error, not a truncation.
        let spec = ext("heading_numbers", vec![("min_level", OptValue::Int(256))]);
        assert_eq!(
            host_error(vec![spec]),
            r#"option "min_level" for extension "heading_numbers" has the wrong type"#
        );
    }

    #[test]
    fn unknown_enum_values_list_the_accepted_ones() {
        let toc = ext("table_of_contents", vec![("list_type", str("dl"))]);
        assert_eq!(
            host_error(vec![toc]),
            r#"unknown value "dl" for option "list_type" of extension "table_of_contents" (accepted: ul, ol)"#
        );
    }

    #[test]
    fn options_reach_the_engine_and_the_last_duplicate_wins() {
        let permalinks = |pairs| render(vec![ext("heading_permalinks", pairs)], "# A\n");
        assert!(!render(vec![], "# A\n").contains('§'));
        let html = permalinks(vec![("symbol", str("¶")), ("symbol", str("§"))]);
        assert!(html.contains('§') && !html.contains('¶'), "{html}");
    }

    /// An empty Elixir list decodes as the first list variant, `Ints`.
    #[test]
    fn empty_lists_fit_either_list_type() {
        assert_eq!(
            Vec::<String>::from_opt(&OptValue::Ints(vec![])),
            Some(vec![])
        );
        assert_eq!(Vec::<u8>::from_opt(&OptValue::Strs(vec![])), Some(vec![]));
        assert_eq!(Vec::<u8>::from_opt(&OptValue::Ints(vec![1, 300])), None);
        assert_eq!(Vec::<String>::from_opt(&OptValue::Ints(vec![1])), None);
    }

    #[test]
    fn hosts_record_the_names_lint_needs_once_each() {
        let host = host(&[ext("tabs", vec![]), ext("img_fence", vec![])]).unwrap();
        assert_eq!(
            host.names,
            [
                "carve.tabs",
                "carve.tab",
                "carve.imgFence.img",
                "carve.imgFence.image"
            ]
        );

        let spec = CarveOptionsEx {
            extensions: Vec::new(),
            positions: false,
            heading_ids: HeadingIdsEx::Lower,
            raw_html: false,
            profile: ProfileEx::Full,
            mode: ModeEx::Static,
            sections: false,
            source_lines: false,
            mention_url: None,
            tag_url: None,
            symbols: Vec::new(),
            smart_typography: true,
            soft_break: SoftBreakEx::Newline,
            heading_shift: 0,
            align_tables: false,
        };
        let lint = LintOptionsEx {
            rules: Vec::new(),
            platforms: Vec::new(),
            upgrade: false,
        };
        let names = ["b", "a", "b"].map(String::from);
        assert_eq!(lint_options(&spec, &lint, &names).extensions, ["b", "a"]);
    }
}

//! Rust mirrors of the `Markup.Djot.*` node structs defined in `lib/markup/djot/nodes.ex`.
//!
//! Field names must match the Elixir struct fields exactly.

use rustler::{Atom, Decoder, Encoder, Env, Error, NifResult, Term};

pub type Attrs = Vec<(String, String)>;

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum ListKindEx {
    Bullet,
    Ordered,
    Task,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum BulletEx {
    Dash,
    Star,
    Plus,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum NumberingEx {
    Decimal,
    AlphaLower,
    AlphaUpper,
    RomanLower,
    RomanUpper,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum ListStyleEx {
    Period,
    Paren,
    ParenParen,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum AlignmentEx {
    Unspecified,
    Left,
    Center,
    Right,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum LinkTypeEx {
    Inline,
    Reference,
    Unresolved,
    Autolink,
    Email,
}

#[derive(Debug, Clone, Copy, NifUnitEnum)]
pub enum PunctuationEx {
    LeftSingleQuote,
    RightSingleQuote,
    LeftDoubleQuote,
    RightDoubleQuote,
    Ellipsis,
    EnDash,
    EmDash,
}

/// Defines one `NifStruct` per node plus the `Node` enum. The decoder dispatches
/// on `__struct__` instead of trying every variant in turn.
macro_rules! nodes {
    ($( $variant:ident => $ex:ident, $module:literal { $($field:ident : $ty:ty),* $(,)? } )*) => {
        $(
            #[derive(Debug, Clone, NifStruct)]
            #[module = $module]
            pub struct $ex { $(pub $field: $ty),* }
        )*

        #[derive(Debug, Clone)]
        pub enum Node { $($variant($ex)),* }

        impl Encoder for Node {
            fn encode<'a>(&self, env: Env<'a>) -> Term<'a> {
                match self { $(Node::$variant(inner) => inner.encode(env)),* }
            }
        }

        impl<'a> Decoder<'a> for Node {
            fn decode(term: Term<'a>) -> NifResult<Self> {
                let module: Atom = term.map_get(rustler::types::atom::__struct__())?.decode()?;
                let name = module.to_term(term.get_env()).atom_to_string()?;
                match name.as_str() {
                    $(concat!("Elixir.", $module) => Ok(Node::$variant(term.decode()?)),)*
                    _ => Err(Error::BadArg),
                }
            }
        }
    };
}

nodes! {
    Section => ExSection, "Markup.Djot.Section" { id: String, nodes: Vec<Node>, attributes: Attrs }
    Heading => ExHeading, "Markup.Djot.Heading" { level: u16, id: String, has_section: bool, nodes: Vec<Node>, attributes: Attrs }
    Paragraph => ExParagraph, "Markup.Djot.Paragraph" { nodes: Vec<Node>, attributes: Attrs }
    Blockquote => ExBlockquote, "Markup.Djot.Blockquote" { nodes: Vec<Node>, attributes: Attrs }
    Div => ExDiv, "Markup.Djot.Div" { class: String, nodes: Vec<Node>, attributes: Attrs }
    List => ExList, "Markup.Djot.List" {
        kind: ListKindEx,
        bullet: Option<BulletEx>,
        numbering: Option<NumberingEx>,
        style: Option<ListStyleEx>,
        start: Option<u64>,
        tight: bool,
        nodes: Vec<Node>,
        attributes: Attrs,
    }
    ListItem => ExListItem, "Markup.Djot.ListItem" { nodes: Vec<Node>, attributes: Attrs }
    TaskListItem => ExTaskListItem, "Markup.Djot.TaskListItem" { checked: bool, nodes: Vec<Node>, attributes: Attrs }
    DescriptionList => ExDescriptionList, "Markup.Djot.DescriptionList" { nodes: Vec<Node>, attributes: Attrs }
    DescriptionTerm => ExDescriptionTerm, "Markup.Djot.DescriptionTerm" { nodes: Vec<Node>, attributes: Attrs }
    DescriptionDetails => ExDescriptionDetails, "Markup.Djot.DescriptionDetails" { nodes: Vec<Node>, attributes: Attrs }
    Table => ExTable, "Markup.Djot.Table" { nodes: Vec<Node>, attributes: Attrs }
    TableRow => ExTableRow, "Markup.Djot.TableRow" { head: bool, nodes: Vec<Node>, attributes: Attrs }
    TableCell => ExTableCell, "Markup.Djot.TableCell" { alignment: AlignmentEx, head: bool, nodes: Vec<Node>, attributes: Attrs }
    Caption => ExCaption, "Markup.Djot.Caption" { nodes: Vec<Node>, attributes: Attrs }
    Footnote => ExFootnote, "Markup.Djot.Footnote" { label: String, nodes: Vec<Node>, attributes: Attrs }
    LinkDefinition => ExLinkDefinition, "Markup.Djot.LinkDefinition" { label: String, url: String, attributes: Attrs }
    CodeBlock => ExCodeBlock, "Markup.Djot.CodeBlock" { language: String, literal: String, attributes: Attrs }
    RawBlock => ExRawBlock, "Markup.Djot.RawBlock" { format: String, literal: String, attributes: Attrs }
    ThematicBreak => ExThematicBreak, "Markup.Djot.ThematicBreak" { attributes: Attrs }
    Text => ExText, "Markup.Djot.Text" { literal: String }
    Span => ExSpan, "Markup.Djot.Span" { nodes: Vec<Node>, attributes: Attrs }
    Emphasis => ExEmphasis, "Markup.Djot.Emphasis" { nodes: Vec<Node>, attributes: Attrs }
    Strong => ExStrong, "Markup.Djot.Strong" { nodes: Vec<Node>, attributes: Attrs }
    Mark => ExMark, "Markup.Djot.Mark" { nodes: Vec<Node>, attributes: Attrs }
    Insert => ExInsert, "Markup.Djot.Insert" { nodes: Vec<Node>, attributes: Attrs }
    Delete => ExDelete, "Markup.Djot.Delete" { nodes: Vec<Node>, attributes: Attrs }
    Superscript => ExSuperscript, "Markup.Djot.Superscript" { nodes: Vec<Node>, attributes: Attrs }
    Subscript => ExSubscript, "Markup.Djot.Subscript" { nodes: Vec<Node>, attributes: Attrs }
    Link => ExLink, "Markup.Djot.Link" { url: String, link_type: LinkTypeEx, nodes: Vec<Node>, attributes: Attrs }
    Image => ExImage, "Markup.Djot.Image" { url: String, link_type: LinkTypeEx, nodes: Vec<Node>, attributes: Attrs }
    Verbatim => ExVerbatim, "Markup.Djot.Verbatim" { literal: String, attributes: Attrs }
    Math => ExMath, "Markup.Djot.Math" { display: bool, literal: String, attributes: Attrs }
    RawInline => ExRawInline, "Markup.Djot.RawInline" { format: String, literal: String, attributes: Attrs }
    FootnoteReference => ExFootnoteReference, "Markup.Djot.FootnoteReference" { label: String }
    Symbol => ExSymbol, "Markup.Djot.Symbol" { name: String }
    SmartPunctuation => ExSmartPunctuation, "Markup.Djot.SmartPunctuation" { kind: PunctuationEx }
    NonBreakingSpace => ExNonBreakingSpace, "Markup.Djot.NonBreakingSpace" {}
    SoftBreak => ExSoftBreak, "Markup.Djot.SoftBreak" {}
    HardBreak => ExHardBreak, "Markup.Djot.HardBreak" {}
    Raw => ExRaw, "Markup.Djot.Raw" { literal: String }
}

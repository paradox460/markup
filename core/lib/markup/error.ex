defmodule Markup.Error do
  @moduledoc """
  Raised (or returned) by the core when it can't resolve a language, a format
  isn't supported, or some other core-level operation fails.

  Reasons:

    * `:no_languages` - no language package is installed
    * `:ambiguous_language` - several are installed and none was chosen
    * `{:unknown_language, id}` - `id` names no installed language
    * `{:unsupported_format, language_id, format}` - the language cannot render `format`
    * `{:safe_html, reason}` - `Markup.safe_html/2` failed
    * `:sanitize_unsupported_in_heex` - `sanitize:` combined with HEEx rendering

  Parse and render failures come back as the language's own exception (e.g.
  `Markup.Djot.Error`).
  """

  defexception [:reason, message: "markup error"]

  @type t :: %__MODULE__{reason: term(), message: String.t()}
end

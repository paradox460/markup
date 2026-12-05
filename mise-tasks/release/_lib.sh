# shellcheck shell=bash
# Shared helpers for the release tasks. Not executable, so mise doesn't list it as a task.

set -euo pipefail

cd "${MISE_PROJECT_ROOT:?run this through mise}"

# Release order: every package depends on `markup`.
# shellcheck disable=SC2034 # Used by the tasks that source this file.
PACKAGES=(markup markup_markdown markup_djot markup_carve)

die() {
  echo "error: $*" >&2
  exit 1
}

# stdout, so mise keeps it in order with the step output.
warn() { echo "warning: $*"; }

step() { printf '\n==> %s\n' "$*"; }

# Fails, or only warns when $dry_run is "true".
fail_or_warn() {
  if [ "${dry_run:-false}" = "true" ]; then warn "$*"; else die "$*"; fi
}

pkg_dir() {
  case "$1" in
  markup) echo core ;;
  *) echo "$1" ;;
  esac
}

# The RustlerPrecompiled module of a NIF package, empty for pure Elixir packages.
pkg_native() {
  case "$1" in
  markup_djot) echo Markup.Djot.Native ;;
  markup_carve) echo Markup.Carve.Native ;;
  esac
}

# The workflow that builds a NIF package's precompiled binaries when its tag is pushed.
pkg_workflow() {
  case "$1" in
  markup_djot) echo release_djot.yml ;;
  markup_carve) echo release_carve.yml ;;
  esac
}

# The `@version` in a mix.exs, read from stdin. The release workflows parse it the same way.
read_version() { sed -n 's/^  @version "\(.*\)"/\1/p' | head -n1; }

# The `{:markup, "..."}` requirement a package publishes with (its MARKUP_HEX branch).
markup_requirement() { sed -n 's/.*do: {:markup, "\([^"]*\)"}.*/\1/p' "$1/mix.exs"; }

version_valid() { elixir -e 'System.halt(if match?({:ok, _}, Version.parse(hd(System.argv()))), do: 0, else: 1)' "$1"; }

version_matches() { elixir -e '[v, r] = System.argv(); System.halt(if Version.match?(v, r), do: 0, else: 1)' "$1" "$2"; }

on_hex() {
  [ "$(curl -s -o /dev/null -w '%{http_code}' "https://hex.pm/api/packages/$1/releases/$2")" = 200 ]
}

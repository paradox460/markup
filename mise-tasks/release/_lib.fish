# Shared helpers for the release tasks. Not executable, so mise doesn't list it as a task.
#
# fish has no `set -e`: every command whose failure should stop the release is
# checked with `or die ...`.

if not set -q MISE_PROJECT_ROOT
    echo "error: run this through mise" >&2
    exit 1
end
cd $MISE_PROJECT_ROOT; or exit 1

# Release order: every package depends on `markup`.
set -g PACKAGES markup markup_markdown markup_djot markup_carve

function die
    echo "error: $argv" >&2
    exit 1
end

# stdout, so mise keeps it in order with the step output.
function warn
    echo "warning: $argv"
end

function step
    printf '\n==> %s\n' "$argv"
end

# Runs a command in a directory under the project root and returns its status. fish's
# `begin ... end` isn't a subshell, so a bare `cd` there would stick.
function in_dir -a dir
    pushd $MISE_PROJECT_ROOT/$dir; or return 1
    $argv[2..]
    set -l result $status
    popd
    return $result
end

# Fails, or only warns when $dry_run is "true".
function fail_or_warn
    if test "$dry_run" = true
        warn $argv
    else
        die $argv
    end
end

function pkg_dir
    switch $argv[1]
        case markup
            echo core
        case '*'
            echo $argv[1]
    end
end

# The RustlerPrecompiled module of a NIF package, nothing for pure Elixir packages.
function pkg_native
    switch $argv[1]
        case markup_djot
            echo Markup.Djot.Native
        case markup_carve
            echo Markup.Carve.Native
    end
end

# The workflow that builds a NIF package's precompiled binaries when its tag is pushed.
function pkg_workflow
    switch $argv[1]
        case markup_djot
            echo release_djot.yml
        case markup_carve
            echo release_carve.yml
    end
end

# The `@version` in a mix.exs, read from stdin. The release workflows parse it the same way.
# `cat` hands the function's stdin to `string`, which doesn't read it on its own.
function read_version
    cat | string match -rg '^  @version "(.*)"' | head -n1
end

# The `{:markup, "..."}` requirement a package publishes with (its MARKUP_HEX branch).
function markup_requirement
    string match -rg 'do: \{:markup, "([^"]*)"\}' <$argv[1]/mix.exs
end

function version_valid
    elixir -e 'System.halt(if match?({:ok, _}, Version.parse(hd(System.argv()))), do: 0, else: 1)' $argv[1]
end

function version_matches
    elixir -e '[v, r] = System.argv(); System.halt(if Version.match?(v, r), do: 0, else: 1)' $argv[1] $argv[2]
end

function on_hex
    test (curl -s -o /dev/null -w '%{http_code}' "https://hex.pm/api/packages/$argv[1]/releases/$argv[2]") = 200
end

# Replaces the first match of `regex` in `file` with `replacement` (a `string replace -r`
# replacement), failing when nothing matched.
function replace_in_file -a file regex replacement
    set -l contents (string collect <$file)
    set -l updated (string replace -r -- $regex $replacement $contents | string collect)
    test "$updated" != "$contents"; or return 1
    printf '%s\n' $updated >$file
end

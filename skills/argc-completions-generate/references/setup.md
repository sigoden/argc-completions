# Setup and shell portability

Read when a tool check fails or before writing shell snippets in `CHOICES`.

## Install

- Run `<REPO_ROOT>/install.sh` once: `argc`/`jq`/`yq` are downloaded on every platform, while `gawk`/`bash >= 5` come from Homebrew on macOS (it prompts) and from the package manager on Linux and Windows, where Git Bash ships `gawk`.
- `<REPO_ROOT>/bin/` is gitignored and holds only what `<REPO_ROOT>/install.sh` provides; the shell integration prepends it to `PATH`.
- Multi-name flags and options need an argc with sigoden/argc#451; an older argc drops the extra spellings at assembly, while verification still reads the legacy `short_name`/`long_name`.

## Environment

- `<REPO_ROOT>/cache/` is gitignored scratch space and `<REPO_ROOT>/completions/` is tracked output: confirm a generated script with `test -s` and verify, never `git status`.
- A `CHOICES` body runs at Tab time with the prerequisites only (`<SKILL_ROOT>/SKILL.md` §Paths and prerequisites): no runtime you introduce, such as `python` or `node`.
- `yq` is optional and allowed only inside `CHOICES` functions; never in `SPEC`, `HINTS`, assembly, verification, or preflight.

## Shell portability

Committed shell must run with both macOS BSD and GNU tools; POSIX is the shared baseline, not a ceiling, so a non-POSIX form is fine when both accept it.

- `sed`: portable forms include `-E`, `-r`, `-u`, `-i.bak` (the suffix must be non-empty and attached), and the `I` substitution flag. Avoid GNU-only `-b`, `-s`, `-z`, long options, regex escapes (`\s`, `\w`, `\+`, `\?`, `\|`), `0,/re/`, `first~step`, and one-line `a`/`i`/`c` text; avoid macOS-only `-a`/`-I`, and never an empty or separated `-i`. Prefer a temporary file over an in-place edit.
- `grep`: portable forms include `-E`, `-F`, `-r`, `-R`, `-o`, `-A`/`-B`/`-C`, `--include`, `--exclude`, and `--line-buffered`. Avoid GNU-only `-P`/`--perl-regexp` and `--null-data`, and macOS-only `-J`, `-O`, `-p`, `--include-dir`, `--mmap`, `--decompress`. Use POSIX classes (`[[:space:]]`, `[[:alnum:]_]`) instead of GNU regex escapes, or use `gawk`.
- `find`: portable forms include `-maxdepth`, `-mindepth`, `-print0`, `-delete`, `-exec ... +`, `-iname`, and `-path`. Avoid GNU-only `-printf`, `-fprintf`, `-regextype`, `-files0-from`, `-newermt`, `-perm /mode`, `-D`, `-O`, and macOS-only `-E`/`-X`; the `-regex` dialect differs, so prefer `-name`/`-path` or `gawk`.
- `gawk`: all text processing uses `gawk`; never `awk`, `nawk`, `mawk`, `gsed`, `ggrep`, or `gfind` (not shipped on macOS).

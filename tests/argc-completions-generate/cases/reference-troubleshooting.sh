#!/usr/bin/env bash
# references/troubleshooting.md: reachable from every workflow reference, an
# index rather than a second manual.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/troubleshooting.md"

# Every workflow reference defers to this document for symptoms.
for workflow in generate-structure add-choice-fns verify compgen compgen-recipes; do
    assert_contains "references link troubleshooting from $workflow.md" \
        "$SKILL_DIR/references/$workflow.md" "troubleshooting.md"
done

# The command-v rows point at the rule owner (compgen.md §1).
doc_contains "$doc" \
    'Redundant `command -v` probe on the root' \
    "command-specific answers" \
    'argc takes `~` as the whole arg suffix'

# Merged rows keep every message prefix a maintainer greps for.
doc_contains "$doc" \
    '`missing fragments for subcommands` / `fragments are not declared by their parent`' \
    '`items[N]: a flag must omit ...`' \
    '`status=invalid reason=hash-mismatch`' \
    '`reason=schema`' \
    '`no block markers`' \
    '`empty STATIC`/`empty CHOICES`' \
    '`command block nesting mismatch`' \
    '`HINTS marker path is not a command block` / `HINTS marker without a command path`' \
    '`HINTS marker duplicated` / A hint never reaches the compile child' \
    '`reserved _static_ function defined outside STATIC` / `dropped static choices`' \
    '`fragment bindings: N item(s) dropped by argc` / `terminated mismatch`' \
    'Cache directory holds a `.txt`'

doc_contains "$doc" \
    "## Cache and hash validation" \
    "reason=hash-mismatch" \
    "reason=help-unavailable" \
    "finalize-cache.sh"

doc_contains "$doc" \
    "A common HINTS line makes every node in the root"

# Stale support claims: install.sh requires argc >= 1.25.0, so a 1.24 note or an
# `num_args` detail would send a maintainer after a build the repo rejects.
# Validator messages are the opposite case — a row that names a message a user
# hit is an improvement, so their absence is not pinned.
doc_lacks "$doc" \
    'argc 1.24.0' \
    'num_args'

helper_finish

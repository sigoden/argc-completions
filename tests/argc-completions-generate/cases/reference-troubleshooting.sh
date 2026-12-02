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

doc_lacks "$doc" \
    'argc 1.24.0' \
    'num_args' \
    '`invalid fragment`' \
    'entries must be objects {value, description}' \
    'invalid choices: each entry must be' \
    'delimiter must be one of' \
    'a prefixed option must have exactly one name' \
    'duplicate name: -x' \
    'Hash changed after a version bump' \
    'Parent description/aliases are stale' \
    'exported name differs' \
    'Regenerate deleted the cache before confirmation'

helper_finish

#!/usr/bin/env bash
# references/verify.md: one row per check, remedy or owning section.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/verify.md"

# STATIC owns generated functions; the formatter owns the block layout.
doc_contains "$doc" \
    'reserved for `STATIC`' \
    "format-choices.sh" \
    "--cmd <name>" \
    "--no-strict"

# Cache hygiene and provenance.
doc_contains "$doc" \
    'non-`.json` files' \
    '`.txt`' \
    'invalid `hash` or `source.command`' \
    'source.command` equals its parent'

# The help probe's exemptions: bridge copies and delegate completions.
doc_contains "$doc" \
    '`_choice_delegate`' \
    'a bridge or `_choice_delegate` completion is exempt'

# HINTS marker symptoms belong to troubleshooting and the pipeline contract;
# verify.md only routes to them.
doc_contains "$doc" \
    '| `HINTS markers` |' \
    'the marker syntax is `<SKILL_ROOT>/SKILL.md` §Pipeline contract'

# Tag and choice-function contracts.
doc_contains "$doc" \
    '`SPEC` defines no `_choice_*` functions' \
    'the root block carries exactly one non-empty `@describe`' \
    'Only a backtick inside a tag signature counts as a reference' \
    'before the first `# {{` marker' \
    'every referenced function must be defined in `CHOICES`, once' \
    '`_argc_util_*` is allowed when the script sources' \
    '| Root description |' \
    'source.kind: none` only warns'

# Merged rows and the exit-status rule live in the header, not in a Summary row;
# a Summary row would restate the exit status the header owns.
doc_contains "$doc" \
    'Block content and fidelity' \
    'never generates fragments' \
    '`--help` lists every option'
doc_lacks "$doc" '| Summary |'

helper_finish

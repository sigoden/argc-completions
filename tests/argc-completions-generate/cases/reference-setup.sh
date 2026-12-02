#!/usr/bin/env bash
# references/setup.md: environment policies and reachability from the workflows.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/setup.md"

doc_contains "$doc" \
    "only inside \`CHOICES\` functions" \
    'never `git status`' \
    "sigoden/argc#451"

# init-shell.sh prepends bin/ to PATH unconditionally; the doc must not claim a
# guard it does not have.
doc_lacks "$doc" \
    "only when it exists and is non-empty"

# Troubleshooting and setup are optional reads reached from every workflow.
for workflow in add-choice-fns compgen compgen-recipes; do
    assert_contains "references link setup from $workflow.md" \
        "$SKILL_DIR/references/$workflow.md" "setup.md"
done

helper_finish

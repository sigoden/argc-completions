#!/usr/bin/env bash
# references/generate-structure.md: cache-first checks, queue, finalize, handoff.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/generate-structure.md"

# Batch compile, preflight report, and assembly invocation.
doc_contains "$doc" \
    "follow it exactly" \
    'preflight.sh [<root>]' \
    'assemble.sh <root> [-c <dir>]' \
    "Do not poll a compile child" \
    "delete-cache.sh <root>" \
    "Ask for confirmation"

# External subcommands: preflight resolves invoke without running help.
doc_contains "$doc" \
    "invoke_source=external-subcommands" \
    "without help probes" \
    "Invoke command: cargo audit" \
    "external-subcommands"

# Cache-first: the status table is the action mapping and each row gates dispatch.
doc_contains "$doc" \
    "The table is the action mapping" \
    "| \`hit\` | Do not dispatch." \
    "root_fragment_exists=0" \
    "Skip this section for a first generation" \
    "§3 does not apply" \
    "dispatch every node directly from §5" \
    "check-fragment.sh" \
    "status=unverified" \
    "finalize-cache.sh" \
    "synced=<n> removed=<n>"

# The compile prompt and the context diff.
doc_contains "$doc" \
    "Completion script:" \
    "Parent help command:" \
    "may be a shell expression" \
    "# >>> DESCRIBE" \
    'root description from `DESCRIBE`' \
    "# >>> DIFF" \
    'only notation, `choice_fn`, and terminated changes' \
    "Pass \`--no-meta\` to emit only \`HINTS\` and \`DIFF\`" \
    'resolved per `<SKILL_ROOT>/SKILL.md` §Pipeline contract' \
    'invalidates every node in the root' \
    "minimal failed fragment from"

# The dispatch prompt and the contract name the same reads: the child may open
# the edge-case reference only through the contract's pointers, so the prompt
# cannot forbid what the contract allows.
doc_contains "$doc" 'references/compile-edge-cases.md'

# A hint edit precedes any compile: it is part of the hash, and a late edit
# would invalidate the node and trigger a second regeneration.
doc_contains "$doc" \
    "Add hints before compiling" \
    "before any other work in that run" \
    "forces a second regeneration" \
    'that path'"'"'s `# %%<path>` section' \
    "global/all-command hint"

# Fragment layout and file-name encoding are owned by fragment-schema.md.
doc_contains "$doc" \
    "one-fragment-per-node layout" \
    'only `<SKILL_ROOT>/scripts/finalize-cache.sh` writes it' \
    'manual `SPEC` edit to notation'
doc_lacks "$doc" \
    '<sub>/<nested>.json' \
    '"source": {"kind": "none"}' \
    "update-subcommand-status.sh"

# The handoff is explicit and its parameters come from the inspector.
doc_contains "$doc" \
    "handoff, not an automatic continuation" \
    "§Inspection" \
    "_static_<fragment path without the root>" \
    "shared-help-missing"

# Preflight owns the cache/output state: the block layout case, the write
# target, and a schema version that is not 1.
doc_contains "$doc" \
    '`new` = normal update with the block layout' \
    '`output_file`: where assembly writes' \
    '`completion_file`/`other_completion_file`' \
    'any value other than `1` recompiles every node with' \
    '--output "$output_file"' \
    '"$output_file" --cache-dir'

# A local bridge copy is read-only; the ban lives in SKILL.md, so this document
# only names the state and points there.
doc_contains "$doc" \
    '`completion_bridge`' \
    'read-only (`<SKILL_ROOT>/SKILL.md` §Choose a workflow)' \
    '`<REPO_ROOT>/bridges/<name>.sh`'
doc_lacks "$doc" \
    'Bridge shortcut' \
    'detect-bridge'

# The orchestrator owns the single retry and the fallback fragment.
doc_contains "$doc" \
    "This is the only retry" \
    "never overwrite an existing one" \
    'Your parent agent id is "<parent-agent-id>"' \
    'send_message({ agent_id: "<parent-agent-id>"'

# Hash and validation detail moved to their owners; the dead identifiers and the
# hash-body sentence would come back as a second owner.
doc_lacks "$doc" \
    "reset-cache.sh" \
    "subtree reset" \
    "_root.txt" \
    "The hash body includes"

# De-duplicated rules: the field set, the dead status key, and the enumeration
# ban are single. The `.txt` claim and the harmless restatements dropped with it
# are not pinned sentence by sentence.
doc_lacks "$doc" \
    "64 lowercase hex" \
    "prompt_region" \
    'never enumerate `<REPO_ROOT>/completions/`'

# One statement per rule: the queue dedup and the derived status are single. Both
# are review questions, not assertions — counting a phrase freezes the wording the
# compressed prose was allowed to change.

helper_finish

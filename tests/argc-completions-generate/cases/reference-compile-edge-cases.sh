#!/usr/bin/env bash
# references/compile-edge-cases.md: the two long-tail compile procedures that
# agents/compile.md keeps behind a trigger — terminated values and shared help.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/compile-edge-cases.md"

# The file is a pointer target, and it says so: it is read from the two
# triggers in the compile contract, never up front.
doc_contains "$doc" \
    "# Compile edge cases" \
    "## Terminated values (\`~\`)" \
    "## Shared help" \
    "\`<SKILL_ROOT>/agents/compile.md\` owns the triggers" \
    "§3.8 or §3.10 pointer"

# Terminated: both triggers, the notation shape, and the warnings a node with a
# command-valued parameter must emit.
doc_contains "$doc" \
    "terminated: false => true" \
    "\`context-terminated-conflict <key>\`" \
    "\`COMMAND\`, \`CMD\`, \`PROGRAM\`, \`PROG\`, \`EXEC\`, \`SCRIPT\`" \
    '"notations": ["<script>", "<args*>"]' \
    "\`no-args-binding <name>" \
    "\`terminated <name> swallows following words; verify with <cmd> ...\`" \
    '`required` stays in the field but is never rendered (`<name>~` alone)' \
    "A terminator token (\`;\`, \`{}\`, \`+\`) is not an item, positional, or notation"

# Shared help: two detection checks, the two permitted slices, the merge rule,
# and the outcome matrix. Nothing here may report a failure.
doc_contains "$doc" \
    'help_files_equal "$parent_txt" "$help_txt"' \
    "Capture the prompt's \`Parent help command\`" \
    "Never put the parent page in \`\$cache_dir\`" \
    "The command-list entry" \
    "The node's usage lines" \
    "Merge by name" \
    "\`[options]\`/\`[OPTIONS]\` is a placeholder" \
    '{"kind":"help","command":"<parent path> --help","section":"<name>"}' \
    "\`shared-help <path>: definitions from the parent section '<name>'" \
    'warn `shared-help-missing <path>: ...`. Never report `failed`' \
    "\`No options.\`: \`items: []\`, no warning" \
    "bundle plugin install PLUGINS [--source=SOURCE]"

# The moved rules must not drift back into the contract: the shape section, the
# validator mechanics, and the return-value sentence are owned by
# <SKILL_ROOT>/agents/compile.md.
doc_lacks "$doc" \
    "Return exactly one compact JSON object"

helper_finish

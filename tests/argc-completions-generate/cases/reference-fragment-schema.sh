#!/usr/bin/env bash
# references/fragment-schema.md: layout, field rules, and the pointers to the
# owners of the rules that moved into scripts or the compile contract.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/helper.sh"
helper_init

doc="$SKILL_DIR/references/fragment-schema.md"

# Layout, file-name encoding, and the minimal failed fragment.
doc_contains "$doc" \
    '<sub>/<nested>.json  path = [root, sub, nested]' \
    'profile%3Amem.json' \
    '"notes": "help unavailable"'

# Both examples are copied by a repair pass, so both must pass the validator:
# the full shape and the minimal failed fragment.
example="$TMP_DIR/schema-example.json"
failed="$TMP_DIR/schema-failed.json"
gawk '/^```json$/ { inside = 1; next } inside && /^```$/ { exit } inside { print }' \
    "$doc" >"$example"
gawk '/"notes": "help unavailable"/ { sub(/^ +/, ""); print; exit }' \
    "$doc" >"$failed"
check "schema example passes the validator" \
    jq_skill_file "$example" -e -f "$NATIVE_SCRIPTS/validate-fragment.jq" \
    --arg key 'demo|remote'
check "minimal failed fragment passes the validator" \
    jq_skill_file "$failed" -e -f "$NATIVE_SCRIPTS/validate-fragment.jq" \
    --arg key 'demo|remote|add'

# Names: any count and any order, with duplicates rejected. A positive spelling
# and its negated form are two items, never two names of one item.
doc_contains "$doc" \
    'One or more names for a flag/option' \
    'any count and any order are accepted' \
    '`prefixed: true` still takes exactly one literal prefix' \
    'A positive spelling and its negated form are two parameters, not two names of one parameter' \
    'rejects `names` containing both `--x` and `--no-x`'

# Notations: modifiers belong to options, and only to the final notation.
doc_contains "$doc" \
    "Notation modifiers: only an option may use them" \
    'arg `notation` never carries one' \
    "colon-introduced comma list"

# Description rules live in the shared jq module; the schema points at it
# instead of restating the pipeline, the terminator table, or path stripping.
doc_contains "$doc" \
    '<SKILL_ROOT>/scripts/description-rules.jq' \
    '<SKILL_ROOT>/scripts/normalize-description.sh' \
    'keeps only the first sentence'
doc_lacks "$doc" \
    '`cf.`' \
    'CJK terminators' \
    'backward-compatible widening' \
    'bash -c'

# Choices are objects and generate STATIC functions.
doc_contains "$doc" \
    '{"value": "a", "description": "First"}' \
    "choices entries must be objects {value, description}" \
    "_static_"

# Both choices and choice_fn are item-level: one list or one binding covers
# every notation, so a multi-value option branches inside the function.
doc_contains "$doc" \
    "One list applies to every value the item consumes" \
    "One binding serves the whole item, including every entry in \`notations\`" \
    "there is no per-notation binding" \
    "<SKILL_ROOT>/references/compgen-recipes.md"

# Shared help, shell expressions, and terminated values.
doc_contains "$doc" \
    '"section": "<name>"' \
    'A terminated arg renders as `<name>~` alone' \
    '<SKILL_ROOT>/references/compile-edge-cases.md' \
    '`hash`' \
    '"hash": ""' \
    "single-line shell expression" \
    "deterministic" \
    "side-effect-free" \
    "the hash covers exactly the canonical text" \
    "SKILL_CACHE_VERSION" \
    "fragment-hash.sh" \
    "context that can change completion behavior" \
    'descriptions, aliases, and paths are excluded'

# Hash mechanics live in fragment-hash.sh and the cache contract; the schema
# only states who computes the hash and what it covers.
doc_lacks "$doc" \
    "NUL SKILL_CACHE_VERSION" \
    "reach the hash only through" \
    "The \`HINTS\` half is the text resolved for that path"

# The DIFF is the only source of a binding or an override.
doc_contains "$doc" \
    'copied only from the `<SKILL_ROOT>/scripts/extract-cmd-context.sh` `DIFF`' \
    'The same `DIFF` may override an item'"'"'s `notations`/`notation` and `terminated`'

helper_finish

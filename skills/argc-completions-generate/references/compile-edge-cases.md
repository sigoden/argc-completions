# Compile edge cases

Two long-tail procedures of the compile contract. `<SKILL_ROOT>/agents/compile.md` owns the triggers, the hash, the validator and the return summary; a compile child reads this file only from the §3.8 or §3.10 pointer there, and reads nothing else from the skill.

## Terminated values (`~`)

The trigger is `<SKILL_ROOT>/agents/compile.md` §3.8; the procedure per trigger:

- the context `DIFF` has `terminated: false => true`: keep its `choice_fn`, clear `repeatable` and `delimiter`, and keep the help-derived `prefixed` (skip with `context-terminated-conflict <key>` if prefixed must be cleared); or
- in one value sequence, a command-family parameter (`COMMAND`, `CMD`, `PROGRAM`, `PROG`, `EXEC`, `SCRIPT`, case-insensitive) is followed by optional/variadic args (`[...]`, `...`, `args`/`arguments`/`ARGS`, or a "multiple" note). Mark the parameter that owns the args: an option keeps every notation and marks its final args notation (`"notations": ["<script>", "<args*>"]`); a separate args positional gets `terminated: true` and its bare notation.

A terminated item keeps `repeatable`, `prefixed`, and `delimiter` off; `required` stays in the field but is never rendered (`<name>~` alone). A terminator token (`;`, `{}`, `+`) is not an item, positional, or notation. Emit the field only when true and warn `terminated <name> swallows following words; verify with <cmd> ...`. A `~` in a path, description, or choice is text. A bare `...`/`*`/`+` after the option name is `repeatable`; inside the final value placeholder it is a notation modifier. If a command-valued parameter has no separate args parameter, leave it false and warn `no-args-binding <name>: command value without its own args parameter`.

## Shared help

Some tools ship no per-subcommand help: `<cmd> <sub> --help` prints the parent page, which holds every child's definitions in its own section. Enter this mode when this node is not the root and either check holds:

- The node's canonical help is identical to the parent page. Capture the prompt's `Parent help command` (which may be a shell expression) into the same temporary directory with `capture_source_command`, canonicalize it, and compare with `help_files_equal "$parent_txt" "$help_txt"`. Never put the parent page in `$cache_dir`. With no parent command (root, `source.kind: none`, older cache), try the parent path's `--help`/`man` fallback once; if that fails, skip the check.
- The node's own text yields no item and no subcommand, and the parent page has a matching entry.

Extract only these two slices from the parent page:

1. The command-list entry: the first entry whose header's first token equals this node's name (also its `-`/`_` variant and aliases). Its body runs to the next non-blank line at most as far indented. Fallback: a heading `<name> OPTIONS` or `OPTIONS FOR <name>`, to the next heading of the same or shallower level.
2. The node's usage lines: lines in `SYNOPSIS`/`USAGE`/`Usage:` (or the leading usage block) whose leading tokens equal this node's full path (aliases accepted). Drop that prefix and classify/parse the remainder per §3.1, §3.4, §3.7 of `<SKILL_ROOT>/agents/compile.md`; `[options]`/`[OPTIONS]` is a placeholder, and `[--branch=BRANCH|--ref=REF]` is two options, not a choices enumeration.

Merge by name: one item per name; the entry body gives the description, the usage line gives notations, order, and requiredness. Keep child commands and value sets found inside the entry; omit `help`. The page's `DESCRIPTION`, top-level `OPTIONS`, every other entry, and `SEE ALSO` belong to the parent or a sibling and never fill this fragment.

`source` records the parent expression and section: `{"kind":"help","command":"<parent path> --help","section":"<name>"}` or `{"kind":"man","command":"man <root>-<parent>","section":"<name>"}`. Warn `shared-help <path>: definitions from the parent section '<name>'; verify with <parent path> help`. For the hash, pass the parent expression with `--command` and the canonical parent page with `--help-file`.

Outcomes:

- `No options.`: `items: []`, no warning.
- Entry exists but gives no definition: `items: []`, succeeded, no `shared-help-missing`.
- Neither entry nor usage line: `items: []`, `subcommands: []`, `status: succeeded`, warn `shared-help-missing <path>: ...`. Never report `failed` and never invent a flag, value, or positional.
- Example: `man bundle-plugin` entry `install` plus `bundle plugin install PLUGINS [--source=SOURCE] ...` yields one arg `plugins` and `--source` through `--path`; `--all` from the sibling `uninstall` entry never appears under `install`.

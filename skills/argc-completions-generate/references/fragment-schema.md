# Fragment schema

Authority for fragment layout and field rules. Read it when validating or repairing a fragment, or when writing a minimal `failed` fragment.

One command node = one fragment:

```text
<REPO_ROOT>/cache/compile/<root>/_root.json           path = [root]
<REPO_ROOT>/cache/compile/<root>/<sub>.json           path = [root, sub]
<REPO_ROOT>/cache/compile/<root>/<sub>/<nested>.json  path = [root, sub, nested]
```

A Windows file name encodes `:` as `%3A` (`profile:mem` -> `profile%3Amem.json`); the JSON `path` keeps the colon on every platform.

```json
{
  "schemaVersion": 1,
  "path": ["demo", "remote"],
  "description": "Manage remotes",
  "aliases": [],
  "meta": [],
  "items": [
    {"kind": "option", "names": ["--foo"], "notations": ["<VALUE>"], "choices": [], "choice_fn": "_choice_foo", "repeatable": false, "prefixed": false, "delimiter": null, "description": "Foo value"},
    {"kind": "option", "names": ["--bar"], "notations": ["<VALUE>"], "choices": [{"value": "a", "description": "First"}, {"value": "b", "description": ""}], "choice_fn": null, "repeatable": false, "prefixed": false, "delimiter": null, "description": "Bar value"},
    {"kind": "arg", "name": "name", "required": true, "repeatable": false, "notation": "<NAME>", "description": "Remote name"}
  ],
  "subcommands": [
    {"name": "add", "aliases": [], "description": "Add a remote", "status": "todo"}
  ],
  "source": {"kind": "help", "command": "demo remote --help"},
  "hash": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  "notes": ""
}
```

| Field | Rule |
|---|---|
| `schemaVersion` | Always `1`. |
| `path` | Matches the fragment location; each segment is a valid command name. |
| `description` | One normalized sentence; `@describe` at the root, `@cmd` for a child, sources in `<SKILL_ROOT>/agents/compile.md` §3.1. |
| `aliases` | Subcommand aliases; no collision with sibling names or aliases. |
| `meta` | `{key, value}` array, root only (a child uses `[]`). Copy root `@meta` lines verbatim; see Meta keys. |
| `items[].kind` | `flag`, `option`, or `arg`. |
| `names` | One or more names for a flag/option, in help order: any count and any order, no duplicates, exactly one for a prefixed option. A negated spelling is its own item (Rules). |
| `name` | Arg only: snake-case identifier. Flags and options must omit it. |
| `repeatable` | Flag/option repeats; an arg takes multiple values. A delimiter requires `repeatable: true`. |
| `prefixed` | Option only, default `false`: the value is attached to the name (`-Xfoo`, `-aos`) through exactly one literal prefix without the trailing `-` (assembly adds it); independent of `repeatable`. |
| `delimiter` | Option/arg, one character or `null`: splits one occurrence (`--type d,f`), one of `,` `:` `;` `@` `\|` `/`, requires `repeatable: true`. Renders `*` plus the character (arg: also `+`). |
| `notations` / `notation` | Option: one entry per value consumed, help order, normalized to `<...>` (empty when it consumes none); arg: one `<...>`. Modifiers are under Rules. |
| `terminated` | Option/arg, default `false`: captures every following argument as its value and renders `~` after the name; excludes `repeatable`, `prefixed`, `delimiter`. Procedure: `<SKILL_ROOT>/references/compile-edge-cases.md` §Terminated values. |
| `required` | Arg only, always present: `true` for required, `false` for optional. |
| `choices` | `{"value": "...", "description": "..."}` objects (both keys required), literal values only. One list applies to every value the item consumes; different enumerations per slot need `choice_fn`. A mixed enumeration (`--shuffle[=SEED\|random\|reverse\|none]`) keeps `choices` empty, puts the literals in `notes`, and warns `mixed-enumeration`. |
| `choice_fn` | String or `null`, a local `_choice_*` name without backticks; it wins over `choices`. One binding serves the whole item, including every entry in `notations`; there is no per-notation binding, so a multi-value option branches on the current slot inside the function (`<SKILL_ROOT>/references/compgen-recipes.md` §*Value slots of one option*). |
| `subcommands[].status` | `todo`, `succeeded`, or `failed`. |
| `source`, `notes` | `source.kind` is exactly `help`, `man`, or `none`; `help`/`man` needs `source.command` (the expression that produced the canonical page), and a shared-help fragment adds `"section": "<name>"` (`{"kind":"help","command":"bundle plugin --help","section":"install"}`). `none` has no `command`. `notes` is a single-line string. |
| `hash` | Required string: 64 lowercase hex for `help`/`man`, `""` for `none`; never hand-edit it. |

Rules:

- `source.command` is a non-empty single-line shell expression that may use `|` and `;` to filter or combine output; it must be deterministic and side-effect-free because cache checks re-execute it, and the hash covers exactly the canonical text it prints. Capture and canonicalization rules are in `<SKILL_ROOT>/agents/compile.md` §1.
- Cache hash: `<SKILL_ROOT>/scripts/fragment-hash.sh` is its only writer; it hashes the canonical help plus the context that can change completion behavior (`HINTS` + `DIFF`), and `META`, `DESCRIBE`, descriptions, aliases, and paths are excluded. `SKILL_CACHE_VERSION` in `<SKILL_ROOT>/scripts/lib.sh` invalidates every cache entry when the schema, hash framing, or canonicalization changes; `<SKILL_ROOT>/references/generate-structure.md` §2 has the rest.
- Minimal failed fragment (help unavailable; reuse it and do not retry):

  ```json
  {"schemaVersion": 1, "path": ["demo", "remote", "add"], "description": "", "aliases": [], "meta": [], "items": [], "subcommands": [], "source": {"kind": "none"}, "hash": "", "notes": "help unavailable"}
  ```

- Descriptions: every fragment, subcommand, flag, option, arg, and choice description keeps only the first sentence of the source help/man text. The rules live once in `<SKILL_ROOT>/scripts/description-rules.jq`: run `<SKILL_ROOT>/scripts/normalize-description.sh` instead of applying them by hand, and `<SKILL_ROOT>/scripts/validate-fragment.jq` rejects a violation. Examples: `Manage remotes.` -> `Manage remotes`; `use /home/you/.local/bin/browser.sh or BROWSER` -> `use BROWSER`.

- `choices` entries are objects: `value` is a non-empty, trimmed, unique literal without `|`, `]`, a backtick, or a control character; `description` follows the description rules and may be empty. A string entry fails validation with `choices entries must be objects {value, description}`.
- Rendering: `choices` whose descriptions are all empty render as the static argc list `[a|b]`; as soon as one description is non-empty, assembly renders `[?`_static_*`]` and emits the generated function in `STATIC` (`<SKILL_ROOT>/references/generate-structure.md` §8).
- An item description must not repeat its `choices`: delete a `[...]`, `(...)`, or `{...}` group, or a colon-introduced comma list such as `Select sort: name,version`, whose values are the same set as the `choices` values. A leading `possible values:` or `one of:` label is ignored and `default:` never matches; only a full-set match is deleted, and a colon list keeps its lead-in (`Select sort: ...` -> `Select sort`). `<SKILL_ROOT>/scripts/normalize-description.sh --choice ...` removes them; `<SKILL_ROOT>/scripts/validate-fragment.jq` rejects a leftover (`description repeats choices`).
- Field interactions: `prefixed` is option-only, and `terminated` and `delimiter` are option/arg only. A non-prefixed flag or option name must not end in `-`; use `prefixed: true`. A prefixed or delimiter option has at most one notation.
- Notation modifiers: only an option may use them, only on its final notation, and only one of `*` (zero or more values), `+` (one or more), or `?` (zero or one), inside the angle brackets; an arg `notation` never carries one (use `required`/`repeatable`). A modifier is not `repeatable`, and `terminated` may coexist with a final one.
- Values in `choices` for `prefixed` and `delimiter` are suffixes or parts, not full tokens: `a`, `s`, `t`, `u` for `-ao-*[a|s|t|u]` (not `-aoa`), and individual split values (`d`, `f` for `--type*,[d|f]`, not the joined string).
- `names` holds every spelling the help lists, in help order; any count and any order are accepted, so never split one option into several items to satisfy ordering. A positive spelling and its negated form are two parameters, not two names of one parameter (`--[no-]foo`, `--foo, --no-foo`, `--foo/--no-foo`), and `<SKILL_ROOT>/scripts/validate-fragment.jq` rejects `names` containing both `--x` and `--no-x`; `prefixed: true` still takes exactly one literal prefix. A name argc cannot parse (for example one with a backtick or pipe) cannot be emitted: keep every other name and record a warning.
- Subcommand lifecycle: every subcommand has its own fragment. A `todo` node is not assembled, a `succeeded` node must have one, a `failed` node keeps a minimal fragment and warns. The fragment set must equal the parents' declarations; `<SKILL_ROOT>/scripts/finalize-cache.sh` removes undeclared fragments.
- `choice_fn` is copied only from the `<SKILL_ROOT>/scripts/extract-cmd-context.sh` `DIFF` in generate-structure; it is never inferred. The same `DIFF` may override an item's `notations`/`notation` and `terminated`, while descriptions, names, and `choices` always come from the new help.
- Structural fields (`names`, `notations`/`notation`, `choices`, `aliases`, `path`) must not contain backticks or newlines. Put function names in `choice_fn`, not in `` `...` `` form.
- A non-null `choice_fn` wins over `choices`: the binding is rendered and no static function is generated.
- Arg suffixes derive from the two booleans: `repeatable` + `required` -> `+`, `repeatable` -> `*`, `required` -> `!`, neither -> none; a delimiter appends to it (`files*,`). A terminated arg renders as `<name>~` alone and skips them, so `required` is recorded but `!~`, `+~`, `*~` cannot come out of a fragment.
- Assembly validates every fragment with `<SKILL_ROOT>/scripts/validate-fragment.jq`; the key is the fragment `path` joined by `|`.

## Meta keys

All `meta` belongs to the root fragment: a child carries `meta: []`, and subcommand meta is neither emitted nor supported. Copy every root `@meta` line verbatim; do not invent keys. These are the keys this skill has a rule for:

| key | Rule | value |
|---|---|---|
| `combine-shorts` | Help-probed: add when the root help lists two or more single-letter shorts and a probe of `<root> -XY` built from two of them either succeeds or fails with a diagnostic naming one letter (`invalid option -- 'x'`). Omit it when the diagnostic names the whole token (`bad option: -pv`), the probe is inconclusive, or the tool uses single-dash long names (`-jar`). | `""` |
| `external-subcommands` | HINTS-gated: add only when this node's HINTS instructs it. Never infer it from help text, plugin/extension wording, or sibling scripts; keep the context entry instead of adding a duplicate. | `""` |
| `inherit-flag-options` | Context only: never add it; it arrives with the copied root `@meta` lines. | `""` |
| `symbol` | Context only: never add it; it arrives with the copied root `@meta` lines. | `<param>` (for example `+toolchain`; a `[?`_choice_*`]` binding is kept as-is) |

# Generate-structure workflow

Read map: §1–2 write scope, §3–7 per-node dispatch, §8 assembly, §9 verify and handoff, §10 on failure.

## 1. Preflight

```sh
bash <SKILL_ROOT>/scripts/preflight.sh [<root>] [--output <file>] [--completion <file>]
```

Keys (absolute `key=value` lines):

- `existing`/`blocks`: `missing` = no script; `unmarked` = no block markers; `new` = normal update with the block layout.
- `completion_file`/`other_completion_file`: the script preflight resolved (OS-specific first, then common) and a second script for the same root in the other location. A script under another platform's directory is never resolved: that root is `existing=0`, the run writes the common path, and the other file is untouched.
- `output_file`: where assembly writes; `completion_file` when it exists, otherwise the common path. Use it verbatim.
- `cache_dir`, `cache_exists`, `root_fragment_exists`: cache path and state.
- `cache_version`: the root fragment's `schemaVersion`; any value other than `1` recompiles every node with `reason=schema`.
- `invoke`/`invoke_source`: how the root runs (§Invocation form).
- `completion_bridge`: the bridge name when `completion_file` binds `_choice_bridge_<name>` in `SPEC`, meaning it is a copy of `<REPO_ROOT>/bridges/<name>.sh`; non-empty means read-only (`<SKILL_ROOT>/SKILL.md` §Choose a workflow).

Rules:

- Preflight does not create `<REPO_ROOT>/cache/compile/<root>`; do that with `mkdir -p "$cache_dir"`.
- It runs the pipeline-tool probe and `command -v <root>` and resolves `invoke` from the host completion script, but never runs `--help`.
- `blocks=unmarked`: stop; ask the user to add the missing markers by hand, or to delete the script for a first generation.
- `root_fragment_exists=0`: first generation (including a recreated empty cache); §3 does not apply.

### Invocation form

`<root>` is the executable and file name, and it keys every path — cache directory, output script, each fragment `path`, each `SPEC` block; `invoke` is only how the root runs and changes no path.

Preflight resolves `invoke` without help probes:

1. `<root>` has no `-`: `invoke=<root>`, `invoke_source=root`.
2. Otherwise the host is the root name before the first `-` (`cargo-llvm-cov` -> `cargo` + `llvm-cov`).
3. Resolve the host completion with the same OS-first lookup. A missing script keeps the root form.
4. If the host script declares `# @meta external-subcommands` before its first `# {{` marker (an unmarked script counts every `@meta` as root-level), use `invoke=<host> <rest>` and `invoke_source=external-subcommands`; only the first dash marks the host (`cargo-llvm-cov` -> `cargo llvm-cov`).
5. Anything else: `invoke=<root>`, `invoke_source=root`.

A meta hit always selects the external form, even when `<root> --help` also works (`git-lfs` -> `git lfs`); never infer the form from `--help` alone and never look for the host meta in `<REPO_ROOT>/cache/compile/`.

Existing fragments keep their recorded `source.command`; to switch one, delete its cache with confirmation (`<SKILL_ROOT>/scripts/delete-cache.sh <root>`) or remove the root fragment, then regenerate.

## 2. Cache contents, hashes, and regeneration

Fragments live under `<REPO_ROOT>/cache/compile/<root>/`, and nothing else belongs there. The one-fragment-per-node layout, the Windows `%3A` encoding, and name resolution are owned by `<SKILL_ROOT>/references/fragment-schema.md`; use the skill's path resolution instead of constructing names by hand.

Help text, canonical text, and parent-page comparisons live in a temporary directory outside the cache and are deleted after use; a `.txt` left in the cache is a hygiene failure in verify.

The `hash` field, `<SKILL_ROOT>/scripts/fragment-hash.sh` as its only writer, and `SKILL_CACHE_VERSION` invalidation are in `<SKILL_ROOT>/references/fragment-schema.md` §Rules.

### Add hints before compiling

When the user asks to add a sentence to `HINTS`, write it before any other work in that run. A fragment's `hash` covers the `HINTS` resolved for its path, so a late hint makes the affected nodes `invalid` and forces a second regeneration.

- Default to the named command: put the line in that path's `# %%<path>` section, creating it when absent.
- Use a common line above the first `# %%` only for a requested global/all-command hint.

### Regenerate intent

When the user asks to regenerate, rebuild, re-crawl, refresh, or start from scratch:

1. Warn that the whole `<root>` cache will be deleted, every node recompiled (time and tokens), and manual fragment corrections lost, while `output_file` survives with its `HINTS`/`CHOICES` and its preferences recovered from `SPEC` and `DESCRIBE` (§4).
2. Ask for confirmation. If the user declines, stop without changing anything.
3. On confirmation, run `bash <SKILL_ROOT>/scripts/delete-cache.sh <root>`, then continue with the first-generation flow from §3.

`<SKILL_ROOT>/scripts/delete-cache.sh` accepts only a full root — never a subpath or `..` — and recreates the cache empty; `regenerate git add` still deletes the entire `git` cache, so report that subtree-only deletion is unsupported.

## 3. Check each node before dispatch

Skip this section for a first generation (`root_fragment_exists=0`): dispatch every node directly from §5. For an existing cache the queue is the recursion mechanism; there is no separate tree scanner. For each pending canonical path, run:

```sh
bash <SKILL_ROOT>/scripts/check-fragment.sh "$root" "${subs[@]}" \
  --cache-dir "$cache_dir" [--completion "$completion_file"]
```

It prints one line such as:

```text
path=git/add status=hit hash=<64-hex>
path=git/remote status=invalid reason=hash-mismatch
path=foo status=missing
path=demo status=failed hash=
path=bar status=unverified reason=help-unavailable
```

The table is the action mapping:

| Status | Action |
|---|---|
| `hit` | Do not dispatch. Read the fragment's `subcommands` and enqueue all of them. |
| `unverified` | Do not dispatch. Reuse the fragment, keep a warning, and enqueue all declared subcommands. |
| `failed` | Do not dispatch. Reuse the minimal `source.kind: none` fragment, keep a warning, and enqueue its subcommands. Only a confirmed full-root cache deletion (or removing that fragment) recompiles it. |
| `invalid` | Dispatch a compile child. `reason=hash-mismatch` is a proven cache miss; `reason=schema` means recompile under the new schema. |
| `missing` | Dispatch a compile child. |

- There is no cross-node help cache; a shared page such as `man tmux` may run once per node that needs it.
- The hash comparison is the only invalidation signal: because `DIFF` is part of the hash, a manual `SPEC` edit to notation, `choice_fn`, or `terminated` is an ordinary `hash-mismatch`. Failure to obtain help is `unverified`, not a recompile.
- Never migrate an old fragment: a missing `hash`, missing `source.command`, or non-empty hash on `source.kind: none` is `invalid` and recompiles from scratch.

## 4. Extract context for a node

Run only when preflight reported `existing=1`; with `existing=0` skip and pass empty context. For each command path:

```sh
bash <SKILL_ROOT>/scripts/extract-cmd-context.sh <path...> \
  --completion <completion_file> --cache-dir <cache_dir>
```

A missing script prints empty output. The format is fixed:

```text
# >>> DESCRIBE
# @describe Demo CLI
# <<< DESCRIBE

# >>> META
# @meta combine-shorts
# <<< META

# >>> HINTS
# - prompt common to every demo command
# %%demo
# - prompt for demo
# %%demo remote
# - prompt for demo remote
# <<< HINTS

# >>> DIFF
# @option --foo
#   notation: <VALUE> => <LEVEL>
#   choice_fn: _choice_old => _choice_new
# @arg v1
#   choice_fn: (none) => _choice_val
# <<< DIFF
```

`DESCRIBE` is the root `@describe` line and appears only for the root. `HINTS` is the prompt text visible to that path, resolved per `<SKILL_ROOT>/SKILL.md` §Pipeline contract. `DIFF` compares the command block's `@option`/`@arg` tags with the baseline fragment and reports only notation, `choice_fn`, and terminated changes; left is the fragment, right the current script, which the child applies. `[?`_static_*`]` is assembly-generated and is not a `choice_fn` change; static `[a|b]` choices are not diffed.

`<SKILL_ROOT>/scripts/extract-cmd-context.sh` reads the baseline from `--fragment` when given, otherwise from `--cache-dir`. A missing fragment is an empty baseline, so a full regenerate recovers every preference from `SPEC` as `(none) => ...` and the root description from `DESCRIBE`. Items the new help adds, removes, or renames produce no row; a row whose item no longer exists is skipped by the child (`context-item-missing`).

Pass `--no-meta` to emit only `HINTS` and `DIFF`, and that output is the cache hash body: a common `HINTS` line invalidates every node in the root, a `# %%<path>` section only that node, and `DESCRIBE`/`META` stay out of the hash. Empty sections still print their markers; pass the output unchanged. A `~` in a tag is structural and reaches `DIFF` as a `terminated` row.

For these fields the script is the desired state, so after editing a fragment directly, assemble before the next generate-structure — otherwise `DIFF` sends it back to the script's values. A bare `<SKILL_ROOT>/scripts/assemble.sh` run does not read this context, so a direct `SPEC` edit is captured only through generate-structure (or `all`).

## 5. Dispatch compile subagents

The full contract is `<SKILL_ROOT>/agents/compile.md`; the child alone fetches help and records the source. Use one subagent per pending path with this prompt:

```text
You are compiling one command node for the argc-completions-generate skill.
Read <SKILL_ROOT>/agents/compile.md and follow it exactly. It is the whole contract; open <SKILL_ROOT>/references/fragment-schema.md only on the validator failure it describes, and <SKILL_ROOT>/references/compile-edge-cases.md only from the §3.8/§3.10 pointers there. Load nothing else from the skill.

Command path: demo remote add
Cache directory: <REPO_ROOT>/cache/compile/demo
Fragment target: <REPO_ROOT>/cache/compile/demo/remote/add.json
Completion script: <REPO_ROOT>/completions/demo.sh
Parent help command: demo remote --help
Context:
<context text, or "(empty)" for a new command>
Your parent agent id is "<parent-agent-id>". Before you finish, send your result to that agent with send_message({ agent_id: "<parent-agent-id>", message: "<the JSON summary>" }).
```

Replace `<SKILL_ROOT>` and `<REPO_ROOT>` with absolute paths before dispatch, so no placeholder reaches the child. Use `Completion script: (none)` when `existing=0`, and `Parent help command: (none)` for the root or when the parent fragment has no `source.command`. Pass the completion path (platform directory included) verbatim, and the parent help command as one string: it may be a shell expression. Omit the `Context` block when empty. When preflight reports `invoke` different from `<root>`, add `Invoke command: <invoke>` after `Parent help command:` for the root and every child (for example `Invoke command: cargo audit`); omit it otherwise. Children use the `invoke` value from their prompt, never derived from their path or parent command.

The child writes the fragment and returns the summary JSON; consume only `status`, `warnings`, `source`, and `subcommands[]`. If subagents are unavailable, follow `<SKILL_ROOT>/agents/compile.md` inline.

For workflow `all`:

- Dispatch the root child in the background.
- Read the binding references (`<SKILL_ROOT>/references/add-choice-fns.md` and the `<SKILL_ROOT>/references/compgen*.md` files) only once §9 reports `next=add-choice-fns`, not while the child runs.
- Keep every node's `warnings` verbatim and collect them across nodes; `<SKILL_ROOT>/references/add-choice-fns.md` §2 matches them by tag, so bind once after the final assembly, never per node.

Do not poll a compile child with `sleep`, `ls`, or `test -f`; the runtime delivers its closing message, and until then do nothing that depends on the fragment.

## 6. Queue, recursion, and node failures

Start by enqueueing the root path. Process breadth-first with 4–6 concurrent compile subagents, depth 6, and a 200-node limit.

After each child result, validate the fragment and enqueue its declared children. For an existing cache, each child gets its own check (§3).

- Deduplicate by canonical path; an alias is never a queue entry.
- A hit or unverified parent enqueues every declared child, so an unchanged tree is still checked node by node.
- A recompiled parent enqueues its new children: existing children with a matching hash are reused and new ones are checked, while an undeclared old fragment is not enqueued and is pruned by finalize, so adding it back later recompiles.
- Status is not a queue signal: a stale `todo` never causes a recompile and a stale `succeeded` never skips a check. Parent `subcommands[].status` is derived data — only `<SKILL_ROOT>/scripts/finalize-cache.sh` writes it from each child's `source.kind` — so never edit a status by hand.

Failure handling:

- Retry a failed node once, with the error text appended to the prompt. This is the only retry; a child never retries internally.
- A node warning `shared-help-missing` is `succeeded` with `items: []`: keep it, do not retry, report it as `succeeded`, never `failed` (`<SKILL_ROOT>/references/compile-edge-cases.md` §Shared help).
- If the retry still leaves no fragment, write the minimal failed fragment from `<SKILL_ROOT>/references/fragment-schema.md` (empty hash); a child normally writes its own, so never overwrite an existing one. Its `source.kind: none` makes finalize derive `failed`; do not write the status yourself.
- If a fragment exists but its parent entry still says `todo`, validate it and continue; finalize recomputes the status from disk.

## 7. Finalize and prune

After the queue is empty and before assembly:

```sh
bash <SKILL_ROOT>/scripts/finalize-cache.sh <root> --cache-dir "$cache_dir"
```

It validates every declared fragment first, refusing to change anything if one is invalid. It then syncs each child's `description`/`aliases` from its parent entry, recomputes the parent status from `source.kind`, and prunes undeclared fragments and empty directories. It prints `synced=<n> removed=<n>`, and assembly continues only when no node is `todo`.

## 8. Assemble

```sh
bash <SKILL_ROOT>/scripts/assemble.sh <root> \
  --cache-dir <REPO_ROOT>/cache/compile/<root> \
  --output "$output_file" \
  --force
```

Usage: `<SKILL_ROOT>/scripts/assemble.sh <root> [-c <dir>] [-o <file>] [--force] [--check|--stdout|--dump-spec|--dump-static] [--context <file>]`; `--help` prints the defaults. `--output` takes preflight's `output_file`, so an OS-specific script is updated in place. `--force` is required when the output exists and is omitted only for a new file; an existing output without block markers is rejected.

Assembly validates fragments, statuses, paths, duplicates, `choice_fn`/`choices`, descriptions, and meta placement with actionable errors, and checks every referenced function is defined locally.

A generated static function is named `_static_<fragment path without the root>_<long option or arg name>`, sanitized to `[A-Za-z0-9_]`; a root-level item has no path segment. A collision, or a name already defined outside `STATIC`, fails assembly and asks for a `choice_fn` binding. Whether a `choices` list renders as `[a|b]` or as a generated function is in `<SKILL_ROOT>/references/fragment-schema.md`.

Within each command block the tag order is `@describe`/`@cmd` -> `@alias` -> `@meta` -> `@flag`/`@option` -> `@arg`. Assembly owns the item order: every flag/option first (in help order), every arg after them, so a fragment that lists an arg among the options still renders canonically, and a `_static_*` function moves with its item.

A new script has no `_choice_*` references or definitions, an empty `HINTS` block, and no `STATIC`/`CHOICES` block.

## 9. Verify and hand off

```sh
bash <SKILL_ROOT>/scripts/verify-completion.sh "$output_file" --cache-dir <REPO_ROOT>/cache/compile/<root>
```

For a brand-new script with no dynamic bindings yet, also pass `--require-no-choice-fns` (or confirm no non-generated `_choice_*` references or functions exist); generated `_static_*` functions are exempt.

After PASS, review fragments and exported parameters for `next=` with the inspections in `<SKILL_ROOT>/SKILL.md` §Inspection (value-taking options and positionals; pipe `.subcommands[]` for nested commands); the review leaves the script unchanged.

Apply the `next=` criterion in `<SKILL_ROOT>/SKILL.md` §Reporting. Add no bindings here. `next=add-choice-fns` is a handoff, not an automatic continuation: a standalone run stops; `all` proceeds.

## 10. Failure handling

On failure, read `<SKILL_ROOT>/references/troubleshooting.md`; fix the symptom in its §Generate and assemble or §Cache and hash validation, then re-run finalize, assembly, and verification.

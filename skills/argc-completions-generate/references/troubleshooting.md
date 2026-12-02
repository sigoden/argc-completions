# Troubleshooting

Read after a check fails: each row maps a message to its cause and to the owner of the fix. Procedures stay in the workflow references; no-candidate isolation is `<SKILL_ROOT>/references/compgen.md` §6.

## Symptom index

| Symptom | Section |
|---|---|
| Fragment, assembly, or root-description message | Generate and assemble; Cache and hash validation |
| `SPEC`/`STATIC` differs, block or tag geometry, any other verify failure | Verify |
| Dynamic candidates missing, wrong, or slow | Choice functions; `<SKILL_ROOT>/references/compgen.md` §6 |
| Hash mismatch, unverified or failed node, cache contents | Cache and hash validation |

## Generate and assemble

| Symptom | Cause | Fix |
|---|---|---|
| `root fragment not found` | Cache missing or root compile failed | Re-run the root node |
| `unprocessed subcommands (status=todo)` | A declared child has no fragment, or the cache was assembled before `<SKILL_ROOT>/scripts/finalize-cache.sh` | Compile the child or write its minimal `failed` fragment, then finalize and assemble (`<SKILL_ROOT>/references/generate-structure.md` §6–8) |
| `missing fragments for subcommands` / `fragments are not declared by their parent` | The fragment set does not match the parents' declarations | Compile the missing child or remove the undeclared file; finalize fixes the parents (`<SKILL_ROOT>/references/fragment-schema.md` §Rules) |
| `static choice function name collision` | Two items sanitize to one `_static_*` name, or the name is already defined outside `STATIC` | Bind a `choice_fn` for one item or rename the colliding function; never hand-edit `STATIC` (`<SKILL_ROOT>/references/generate-structure.md` §8) |
| `description repeats choices: (a, b)` | The description repeats a static enumeration | Delete the matching `[...]`/`(...)`/`{...}` group (`<SKILL_ROOT>/scripts/normalize-description.sh --choice` does it) and re-run the validator |
| `items[N]: a flag must omit ...` / `an arg must omit ...` / `an arg requires required` | A field belongs to another kind | Move `prefixed`/`delimiter`/`notations`/`required` to the kind that takes them; the per-kind key set is `<SKILL_ROOT>/agents/compile.md` §3.7 |
| `items[N]: terminated must be a boolean and cannot combine ...` / `only the final option notation may carry one * + ? modifier` | A structural field has a shape argc cannot render | Keep `repeatable`/`prefixed`/`delimiter` off a terminated item and one modifier on the final option notation (`<SKILL_ROOT>/references/fragment-schema.md` §Rules, `<SKILL_ROOT>/references/compile-edge-cases.md` §Terminated values) |
| `argc` parse error on `@arg name!~`, `name+~`, or `name*~` | A hand-edited `SPEC` or a stale assembled line paired a suffix with `~` | argc takes `~` as the whole arg suffix: keep `required` in the fragment and re-run `<SKILL_ROOT>/scripts/assemble.sh` instead of editing `SPEC` |
| `~` missing after regenerate, or a notation modifier missing | Compile dropped a structural marker | Set `"terminated": true` on the item or keep the final notation's modifier, then assemble (`<SKILL_ROOT>/references/compile-edge-cases.md` §Terminated values) |
| `context-item-missing <key>` | A `DIFF` row targets an item the new help no longer produces | The row is skipped; drop the stale `SPEC` tag if it is still there (`<SKILL_ROOT>/references/generate-structure.md` §4) |
| `context-terminated-conflict <key>` | The `DIFF` asks for `~` but the new help item is `prefixed` | Keep the prefixed shape and clear `repeatable`/`delimiter` in the fragment, or drop the `~` from `SPEC` and re-assemble (`<SKILL_ROOT>/references/compile-edge-cases.md` §Terminated values) |
| `missing choice function definitions` / `undefined choice functions` | A `choice_fn` has no definition in `CHOICES` | Add the function before the final eval, or clear `choice_fn` (`<SKILL_ROOT>/references/add-choice-fns.md` §3) |
| `argc --argc-export` fails on a line, or reports a jq parse error | A malformed tag or function, or stderr merged into jq | Fix the reported line; keep the export's stdout in a file and read stderr separately, so never `2>&1 \| jq` (`<SKILL_ROOT>/SKILL.md` §Inspection) |
| `root description: missing @describe` | The root fragment `description` is empty, or a `source.kind: none` root recorded no description | Set `description` in `_root.json` from the help summary or the man `NAME` line, then re-assemble; the `none` variant only warns, so `--no-strict` accepts it (`<SKILL_ROOT>/agents/compile.md` §3.1) |
| `root description: @describe is empty` / `more than one @describe` | A hand edit left the tag empty or duplicated it | Restore exactly one non-empty line through the root fragment description; `SPEC` is assembly output |
| A file editor rejects the script as changed since it was read | Formatting or assembly rewrote the whole script | Re-read before editing, and batch `CHOICES` edits before the first assemble |

## Choice functions

| Symptom | Cause | Fix |
|---|---|---|
| `SPEC differs from fragments` | Hand edit, stale assemble, or a fragment edited without assembling | Update the fragment and run `<SKILL_ROOT>/scripts/assemble.sh`; never patch the block |
| `STATIC differs from fragments` | Hand-edited `STATIC`, stale assemble, or a described `choices` edit without assembling | Re-run assembly; `STATIC` is generated, never patched (`<SKILL_ROOT>/references/generate-structure.md` §8) |
| `duplicate choice function definitions` | Appended twice | Keep one definition |
| `CHOICES format: would format` | Unsorted, or a name outside `_choice_*`/`_helper_*` | Run `<SKILL_ROOT>/scripts/format-choices.sh <completion.sh>`, then re-assemble and verify |
| `cannot rename ... both map to` / `... used as a shell variable` | Two names normalize to one `_helper_*`, or the name is also a variable | Rename one of them and re-run the formatter |
| `... is referenced outside CHOICES` | A `choice_fn` in `SPEC` still uses the old name | Update the fragment, re-assemble, then format (`<SKILL_ROOT>/references/add-choice-fns.md` §3) |
| Function prints nothing | An early return, wrong cwd, or a missing tool | Use the isolation flow in `<SKILL_ROOT>/references/compgen.md` §6 |
| Hand-assembled `__argc_*` control lines or manual splitting | The mandatory helper/recipe lookup was skipped | Rebuild the body from the matching helper (`<REPO_ROOT>/utils/_argc_utils.sh` §*Section map*) or recipe, then re-run the gate (`<SKILL_ROOT>/references/add-choice-fns.md` §2 *Helpers*) |
| Redundant `command -v` probe on the root or a prerequisite | The root exists while its completion runs, and the prerequisites are always installed | Remove the probe and call the command directly (`<SKILL_ROOT>/references/compgen.md` §1) |
| One value has command-specific answers but only one branch is implemented (`ip` vs `ifconfig`, `wl-copy` vs `xclip`) | A platform assumption baked into a single branch | Select the branch with `command -v` (`<SKILL_ROOT>/references/compgen.md` §1) |
| Compgen times out | Network/slow query per keystroke | Reproduce with `<SKILL_ROOT>/scripts/test-compgen.sh -t`; fix by caching the query (`_argc_util_cache`), capping it, or dropping the binding |
| Compgen passes but candidates are wrong, differ in a shell mode, or `grep -x` finds nothing | Shifted word position, no candidate-level check, or a raw stream read instead of the candidate view | Assert values with `<SKILL_ROOT>/scripts/test-compgen.sh`; a shell mode post-processes the list, so `generic` is the only oracle (`<SKILL_ROOT>/references/compgen.md` §6) |
| Static choices disappeared | A binding replaced them | Restore `choices`, or keep the dynamic source (`<SKILL_ROOT>/references/add-choice-fns.md` §Ownership) |
| `choice_fn` rejected | Not string/null, or written in the tag form | Use a local function name such as `_choice_name` (`<SKILL_ROOT>/references/fragment-schema.md` §Rules) |
| `compgen` prints `__argc_value=<NOTATION>` or nothing for a value with `choice_fn` | No item owns that spelling, or the binding was set on a stale split item | Match the name against `.names` (`.name` for an arg), set `choice_fn` on the owning item, and confirm `.choice.type == "Fn"` (`<SKILL_ROOT>/references/add-choice-fns.md` §3) |

## Verify

| Symptom | Cause | Fix |
|---|---|---|
| `missing final argc eval` / `help output is empty` | The eval was removed, moved, or exits early | Restore `command eval "$(argc --argc-eval "$0" "$@")"` after the blocks; a bridge or `_choice_delegate` completion is exempt (`<SKILL_ROOT>/references/verify.md` §Checks) |
| `help output failed` | Syntax/tag error or missing function | Run `bash <completion.sh> --help` and fix the reported line |
| `no block markers`, `block markers must appear exactly once ...`, `block order must be ...`, `empty STATIC`/`empty CHOICES` | A hand edit, an older render, or an empty marker pair | Re-run `<SKILL_ROOT>/scripts/assemble.sh <root> --force`; markers are assembly output and empty optional blocks are dropped (`<SKILL_ROOT>/SKILL.md` §Pipeline contract) |
| `command block marker count mismatch` / `command block nesting mismatch` | An unclosed `# {{`/`# }}`, or a wrong parent path or depth | Close the block and fix the fragment path, then re-assemble |
| `HINTS contains non-comment lines` | Shell code in the prompt | Prefix prompt lines with `#` |
| `HINTS marker path is not a command block` / `HINTS marker without a command path` | The `# %%<path>` is a typo, an alias, a removed command, or absent | Use the canonical path (`# {{ ...` or the root name), or drop the marker and keep the text as a common line |
| `HINTS marker duplicated` / A hint never reaches the compile child | The same path appears twice, or the marker does not match the path (wrong depth, alias, extra word) | Keep one section per path and check it against `grep -n '^# {{ ' <completion.sh>`; `<SKILL_ROOT>/scripts/extract-cmd-context.sh <path...>` prints exactly what the child receives |
| `CHOICES must not contain structural tags` | Tags pasted into the dynamic block | Move them to fragments and re-assemble |
| `SPEC must not define completion functions` | `_choice_*` pasted into the generated block | Compare with `<SKILL_ROOT>/scripts/assemble.sh --dump-spec`; move it to `CHOICES` |
| `reserved _static_ function defined outside STATIC` / `dropped static choices` | A `_static_*` function was written outside `STATIC`, or a described `choices` item lost its generated function | Move the logic to a `_choice_<param>` function and bind `choice_fn`; the prefix belongs to assembly (`<SKILL_ROOT>/references/add-choice-fns.md` §4) |
| `unknown comment tags` / `tag order must be ...` | A typo, an unsupported tag, or a block that regressed to `@arg` before `@flag`/`@option` (hand edit or older render) | Fix or remove the tag, then re-run assembly; never hand-sort tag lines (`<SKILL_ROOT>/references/verify.md` §Checks) |
| `choice functions defined after final eval` | Appended after the eval | Move the definition before the eval (`<SKILL_ROOT>/references/add-choice-fns.md` §4) |
| `fragment bindings: N item(s) dropped by argc` / `terminated mismatch` | A `names` pair argc cannot parse, or a binding and a termination the export does not reflect | Read the `NOTE binding:`/`NOTE terminated:` lines; fix `names`/`choice_fn`/`terminated` in the fragment, re-assemble (`<SKILL_ROOT>/references/fragment-schema.md`) |
| `cache-dir requires a script with ... blocks` | Legacy script plus `--cache-dir` | Check `grep '^# >>>' <completion.sh>`, run assembly once, then verify |
| compgen `command not found` | A tool that may be absent is called without a probe | Add `command -v` and return 0, or use `--skip-compgen`; a probe on the root or a prerequisite is the bug, not the fix (`<SKILL_ROOT>/references/compgen.md` §1) |
| A terminated value keeps swallowing words (`cmd -<TAB>` lists nothing, or post-terminator words complete the option) | argc `~` consumes to the end of the line and does not stop at a terminator; a lone `-` becomes a value | Expected argc behavior: keep `terminated` and report the limitation |
| Shell has no completion but verify passes | Shell/path/OS mismatch | Check `ARGC_COMPLETIONS_ROOT`, `ARGC_COMPLETIONS_PATH`, `argc_scripts`, the OS directory, and a reload; re-run `<REPO_ROOT>/scripts/init-shell.sh <shell>` |

## Cache and hash validation

| Symptom | Cause | Fix |
|---|---|---|
| `status=invalid reason=hash-mismatch`, or `reason=schema` (missing `hash`/`source.command`, empty or control-character command, non-empty hash on `none`) | The HINTS body, the notation/`choice_fn`/`terminated` context `DIFF`, or the canonical help changed, or the fragment predates the current schema | Let the queue dispatch that node; there is no migration and the hash is never hand-edited (`<SKILL_ROOT>/references/generate-structure.md` §3) |
| A common HINTS line makes every node in the root `hash-mismatch` | Common lines precede the first `# %%` marker and are part of every node's hash body | Expected: the subtree recompiles once; a `# %%<path>` section changes only that node |
| `status=unverified reason=help-unavailable`, or `status=failed hash=` on a `source.kind: none` fragment | The source expression failed, timed out, or printed nothing (a pipeline's status is its last command's) | Reuse the fragment, keep the warning, and do not dispatch; recompile only after confirming the expression works or after a confirmed `<SKILL_ROOT>/scripts/delete-cache.sh <root>` |
| `source.command` is not reproducible, or the hash is stable while the captured text is an error message | The fragment records a fallback, a nondeterministic or state-changing expression, or a pipeline whose last command succeeded | Record the deterministic, side-effect-free expression that produced the help, with a status that reflects failure (`set -o pipefail` or `&&`) (`<SKILL_ROOT>/references/fragment-schema.md` §Rules) |
| Root description is missing but `status=hit` | `description` and the context `DESCRIBE` line are excluded from the cache hash, so a missing description never becomes `invalid` | Set `description` in `_root.json` and re-assemble; the next verify fails until the root block has one |
| Cache directory holds a `.txt`, a probe leftover, an unexpected file, or a fragment with an invalid `hash`/`source.command` | An old cache, a raw capture, or a stale node | Delete the file or recompile the node; the cache holds only `.json` fragments (`<SKILL_ROOT>/references/generate-structure.md` §2) |
| Stale fragment remains after a subcommand was removed | The tree shrank but finalize has not run | Run `<SKILL_ROOT>/scripts/finalize-cache.sh <root> --cache-dir <dir>` before assembly |
| The completion script was replaced, or its `HINTS`/`CHOICES` vanished after a regenerate | `<SKILL_ROOT>/scripts/delete-cache.sh` rebuilds only the cache; the script is not a cache artifact | Restore the script from VCS: `<SKILL_ROOT>/scripts/delete-cache.sh` never touches `output_file`, and the cache is rebuildable while hand edits are not |

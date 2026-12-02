# Add-choice-fns workflow

Add dynamic completion candidates to an existing generated script. Candidate protocol, context variables, and debugging are in `<SKILL_ROOT>/references/compgen.md`; helper signatures in `<REPO_ROOT>/utils/_argc_utils.sh`; composed recipes in `<SKILL_ROOT>/references/compgen-recipes.md`; tool rules in `<SKILL_ROOT>/references/setup.md`; failures in `<SKILL_ROOT>/references/troubleshooting.md`. The §2 *Helpers* lookup is mandatory before the first function body.

## Ownership

Edit only the `CHOICES` block and the matching fragment item's `choice_fn`/`choices`. The block contract is in `<SKILL_ROOT>/SKILL.md` §Pipeline contract. Structural definitions — command names, flags, options, args, aliases, notations, and descriptions — stay as they are.

## 1. Preconditions

Resolve `<completion.sh>` and the cache directory from `<SKILL_ROOT>/scripts/preflight.sh <root>` (`completion_file`, `cache_dir`). `<SKILL_ROOT>/scripts/verify-completion.sh <completion.sh> --cache-dir <REPO_ROOT>/cache/compile/<root>` must PASS. A script with no blocks goes to `all`; an incomplete cache, or one with `todo` nodes, finishes generate-structure first.

## 2. Inventory

Run the three `<SKILL_ROOT>/SKILL.md` §Inspection commands; the export lands in `/tmp/export.json`. The summaries give the existing `choice`, `choice_fn`, `prefixed`, `delimiter`, and `terminated` values.

The export holds one object per command: `name`, `flag_options`, `positionals`, `subcommands`. There is no top-level `.options` array, and `flag_options` is an array of entries, so filter it rather than indexing it. `names` holds every spelling; `id` is argc's canonical identifier, not necessarily the first name, and suffixes `$argc_<id>`. Read one entry:

```sh
jq -c '.flag_options[] | select(.id == "<id>")' /tmp/export.json
```

Skip flags; values with a non-null `choice`; complete static enumerations (described or not); path notation; and free text (message, name, url, regex, number). A terminated value is not free text: it holds a command line and has an enumerable source. A `list` subcommand or a `--list*` option is a signal that a `name`/`id`/`key` is enumerable, not free text: bind what it prints wherever the same resource is consumed, including on the `list` subcommand itself.

### Helpers

Writing a `_choice_*`/`_helper_*` body has a mandatory lookup, regardless of what you think you know:

1. Read both section maps in full: `<REPO_ROOT>/utils/_argc_utils.sh` §*Section map* and `<SKILL_ROOT>/references/compgen-recipes.md` §*Section map*.
2. Read the section of each helper you call and of the recipe matching the value shape. A section is a signature, a sample, and constraints; extract one instead of reading the whole file:

   ```sh
   grep -n '^# ## ' <REPO_ROOT>/utils/_argc_utils.sh
   gawk '/^# ## _argc_util_comp_multi /, /^_argc_util_comp_multi\(\) \{/' <REPO_ROOT>/utils/_argc_utils.sh
   ```

3. Write the body from those samples. Do not assemble `__argc_prefix`, `__argc_filter`, `__argc_suffix`, `__argc_value`, or `__argc_cd` by hand, and do not hand-split a `prefixed`/`delimiter` word.
4. If neither reference covers the shape, compose helpers in a local wrapper first. Hand-assembled control lines are the last resort: report the uncovered shape and the lines used so it can become a helper or recipe.

Use `_argc_util_*` for splitting, paths, transforms, and delegation, and source them from `CHOICES` with `<REPO_ROOT>/utils/_argc_utils.sh` §*Source guard*. Read option values from `$argc_<id>` (`<SKILL_ROOT>/references/compgen.md` §2). Tool-specific values (git refs, container images, HTTP methods/headers, ssh options) come from a query, not a literal list.

Read generate-structure's warnings first and match by tag: `mixed-enumeration` means `choices: []` is intentional — bind a `_choice_*` that prints the literals instead of restoring `choices`; `no-args-binding` means a command-valued item may still need `terminated` (§3 *Command-valued binding*); `shared-help` is informational and binds like any other; `shared-help-missing` means no definition was available, so there is nothing to bind.

## 3. Choose a binding

1. Add or update the function in `CHOICES`: `_choice_*` for a tag-bound entry point, `_helper_*` for an internal helper; if it calls `_argc_util_*`, add the single §*Source guard*.
2. Set the matching fragment item's `choice_fn` to the plain function name (no backticks). If the binding replaces a static list, set `choices` to `[]`; `<SKILL_ROOT>/scripts/set-choice-fns.sh` does this, including for a described list rendered as `[?`_static_*`]`.

Fragment lookup: one fragment per node under `<REPO_ROOT>/cache/compile/<root>/` (`<SKILL_ROOT>/references/fragment-schema.md`). Set the item for exactly one parameter; stop and report if no item matches, and add or rename no items.

A multi-value option is still one item: keep every notation and bind the item once. Do not split the option into several items; branch on the slot inside the function (`<SKILL_ROOT>/references/compgen-recipes.md` §*Value slots of one option*).

### Multi-notation options

One binding serves every slot, so write a dispatcher, not one function per notation.

1. Inventory every notation in order, recording a source or `none` for each:
   - `-D <chain> <rulenum?>`: slot 1 chains, slot 2 rule numbers of slot 1's chain, slot 3+ none.
   - `-P <chain> <target>`: slot 1 built-in chains, slot 2 the literals the help lists (`ACCEPT`, `DROP`).
   - `-E <old-chain> <new-chain>`: slot 1 user chains, slot 2 none (the new name is free text).
2. Never use `${#argc_<id>[@]}` as an index into stored values; read an earlier value with `${argc_<id>[0]}`.
3. `case` on the slot `${#argc_<id>[@]}` (`<SKILL_ROOT>/references/compgen.md` §2) and return 0 with no output for a slot that has no source. A later slot must never repeat the previous slot's candidates.
4. argc applies a static `choices` list to every value while binding empties `choices` for the whole item, so the function must reprint those literals in the slot that owns them.
5. A free-form remainder (`expression`, `args`) is a slot with no source and may contain further options; how that notation is modeled belongs to compile (`<SKILL_ROOT>/agents/compile.md` §3.4).
6. A `repeatable` item counts all occurrences in `${#argc_<id>[@]}`: use the slot formula in `<SKILL_ROOT>/references/compgen-recipes.md` §*Value slots of one option* instead of the simple `case`.

With one helper per source, the dispatcher stays small:

```sh
# @option -D --delete[?`_choice_delete`] <chain> <rulenum?>
_choice_delete() {
    case "${#argc_delete[@]}" in
    1) _helper_chains ;;
    2) _helper_rulenum "${argc_delete[0]}" ;;
    esac
}
```

When one option is split across items (one name each — an older fragment, since compile emits one item per parameter), set `choice_fn` on **every** item. The ids differ, so a function reading `$argc_<id>` must switch to `argc__option` (`<SKILL_ROOT>/references/compgen.md` §2) or use an id-independent source.

**Command-valued binding.** When the item's name or notation is a command-family token (`COMMAND`, `CMD`, `PROGRAM`, `PROG`, `EXEC`, `SCRIPT`, case-insensitive), or its description says it executes a command, and the completion needs the command plus its arguments, use `<SKILL_ROOT>/references/compgen-recipes.md` §*Command in a terminated option*, §*Command plus terminated args*, or §*Command in a terminated positional*. `_choice_command` completes the executable and `_choice_command_args` delegates with `_argc_util_comp_subcommand 0`. Set `terminated: true` on the same item when compile did not mark it and its `repeatable`, `prefixed`, and `delimiter` allow it, and never fake the behavior with `repeatable` or a `delimiter`: stop and report instead of overriding them. Leave `required` alone: a terminated arg renders `~` alone, so a required command positional stays `required: true` (`<SKILL_ROOT>/references/fragment-schema.md`).

Bind the fragment. One call carries every binding for that fragment (atomic and validated, and it empties `choices` for bound items); the trailing `~` before the bracket sets `terminated: true`:

```sh
fragment="<REPO_ROOT>/cache/compile/<root>/<...>.json"
bash <SKILL_ROOT>/scripts/set-choice-fns.sh "$fragment" '--foo[`_choice_foo`]'
bash <SKILL_ROOT>/scripts/set-choice-fns.sh "$fragment" \
  '--output[`_choice_output`]' '--format[`_choice_format`]' \
  '--eval-command[`_choice_value`]' '-ex[`_choice_value`]' '--command~[`_choice_command_args`]'
```

Quote each binding with single quotes: inside double quotes the backticks run command substitution. A name that ends in `~` cannot be written as a binding because its trailing `~` reads as the terminated marker; bind that item by its other name.

## 4. Function placement and naming

- Put functions between `# >>> CHOICES` and `# <<< CHOICES`, before the final eval, with the single library source guard at the top. An absent block means no dynamic functions: add the markers before writing the first function, because a definition outside the block fails `<SKILL_ROOT>/scripts/format-choices.sh`.
- Only top-level `_choice_*`/`_helper_*` may appear there; the formatter renames every other name to `_helper_<name>` and sorts the block.
- Name new functions `_choice_<param>`, or `_choice_<subcmd>_<param>` when the same param has different sources per subcommand. Reuse an existing function; duplicate definitions fail verify.
- Bind a local `_choice_<param>` wrapper instead of copying a helper into the script, and put early returns, caching, and context handling in it.
- Function bodies follow `<SKILL_ROOT>/references/compgen.md` §1–2 for output, context, and tool probes.
- A choice function must be callable from the script's top level; do not rely on a command function having run.

## 5. Batch, assemble, test

Formatting, assembly, and verification each rewrite or re-read the whole script: do every edit for the batch first, pass the gate once, and re-read the script before the next edit.

1. Edit phase — no `<SKILL_ROOT>/scripts/format-choices.sh` and no `<SKILL_ROOT>/scripts/assemble.sh` between edits:
   - add or update every `CHOICES` function the batch needs;
   - run `<SKILL_ROOT>/scripts/set-choice-fns.sh` once per fragment with every binding in that fragment (atomic and validated).

   Keep a batch to one node or about ten bindings, so a failure is easy to localize.

2. Gate — once per batch:

   ```sh
   bash <SKILL_ROOT>/scripts/format-choices.sh <completion.sh>
   bash <SKILL_ROOT>/scripts/assemble.sh <root> --cache-dir <REPO_ROOT>/cache/compile/<root> \
     --output <completion.sh> --force
   bash <SKILL_ROOT>/scripts/verify-completion.sh <completion.sh> --cache-dir <REPO_ROOT>/cache/compile/<root>
   ```

   The gate is cheap and idempotent: after fixing a failure, re-run all three instead of bisecting. Exception: when one binding's candidate protocol is still uncertain (a new helper, an unknown split, an external service), gate that binding alone first.

3. Compgen the option's own word (not a value followed by an empty positional):

   ```sh
   argc --argc-compgen generic <completion.sh> <root> --foo ''
   argc --argc-compgen generic <completion.sh> <root> <sub> --foo ''
   ```

   A value followed by an empty positional (`--foo value ''`) completes the next word, not `--foo`; for a terminated command or positional that next word is the command or positional. Assert values with `<SKILL_ROOT>/scripts/test-compgen.sh` rather than a hand-written pipeline; shell-specific modes are integration smoke, not a candidate oracle.

   For a multi-notation option, test every slot: `--pair ''` (slot 1), `--pair left ''` (slot 2), and `--pair left right ''` (no candidates, arity exhausted). Assert that slot 1's candidates are absent from slot 2 with `-a '^<slot1-candidate>$'`.

4. Candidate-level checks on top of those assertions (`<SKILL_ROOT>/references/compgen.md` §6): give each source a unique target name and distinct content so a wrong source is visible, assert one known candidate and a no-candidate case, and cover an empty directory and a prefix filter, both exiting 0.

5. Leave timeouts to argc and the shell: do not wrap an external service in `timeout` (`<SKILL_ROOT>/references/compgen.md` §1).

## 6. Failure handling

Read `<SKILL_ROOT>/references/troubleshooting.md` §Choice functions, fix the `CHOICES` block or the fragment `choice_fn`, then re-run the §5 gate.

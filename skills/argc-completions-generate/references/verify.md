# Verify workflow

`<SKILL_ROOT>/scripts/verify-completion.sh` is read-only: it validates an existing completion script and never edits it. Each check prints `PASS`/`WARN`/`FAIL`, the exit status is 0 only when every check passes, and a warning fails unless `--no-strict`. `--help` lists every option; fix the first failure and re-run, since each `FAIL` line names the rule and `<SKILL_ROOT>/references/troubleshooting.md` §Verify maps it to a fix.

```sh
bash <SKILL_ROOT>/scripts/verify-completion.sh <completion.sh> [--cache-dir <dir>] [--cmd <name>] [--require-no-choice-fns] [--skip-compgen] [--no-strict] [-v]
```

The command name is derived from the path: `<REPO_ROOT>/completions/cargo/audit.sh` -> `cargo audit`, the `linux/`, `macos/`, or `windows/` segment is dropped, and any other path -> its basename without `.sh`. Use `--cmd` only for unusual layouts, and never move the file to suit the name.

A bridge completion (it binds `_choice_bridge_<name>`, a copy of `<REPO_ROOT>/bridges/<name>.sh`) never generates fragments, so `--cache-dir` is reported and ignored.

## Checks

| Check | Action or authority |
|---|---|
| File and syntax | Fix the shebang or the `bash -n` failure. |
| Help output | Make `bash <completion.sh> --help` exit 0 and print output; a bridge or `_choice_delegate` completion is exempt. |
| Blocks | Add missing markers by hand, re-run assembly, or drop an empty `STATIC`/`CHOICES` pair. |
| Block content and fidelity | Re-run assembly for `SPEC`/`STATIC` (a hand edit fails), and fix `HINTS` by hand or `CHOICES` with `<SKILL_ROOT>/scripts/format-choices.sh`; the `_static_` prefix is reserved for `STATIC` functions. |
| `HINTS markers` | `<SKILL_ROOT>/references/troubleshooting.md` §Verify; the marker syntax is `<SKILL_ROOT>/SKILL.md` §Pipeline contract. |
| Comment tags | `@meta` belongs to the root block, before the first `# {{` marker. Re-assemble, never hand-sort tags. |
| Root description | Set `description` in the root fragment and re-assemble: the root block carries exactly one non-empty `@describe`. A root fragment with `source.kind: none` only warns, and a bridge completion is exempt. |
| Completion functions | `<SKILL_ROOT>/references/add-choice-fns.md` §4; `SPEC` defines no `_choice_*` functions, and every referenced function must be defined in `CHOICES`, once. Only a backtick inside a tag signature counts as a reference, and `_argc_util_*` is allowed when the script sources `<REPO_ROOT>/utils/_argc_utils.sh`. |
| Export | Fix tags until `argc --argc-export` returns `name`, `flag_options`, `positionals`, and `subcommands`. |
| Fragment bindings | `<SKILL_ROOT>/references/fragment-schema.md`; fix a dropped `names[]`, `choice_fn`, or `terminated` there, then re-assemble. |
| Cache hygiene | `<SKILL_ROOT>/references/generate-structure.md` §2; remove `.txt` or other non-`.json` files, recompile a fragment with an invalid `hash` or `source.command`. |
| No-choice mode | `--require-no-choice-fns` removes non-generated choice references and definitions. |
| Compgen smoke | `<SKILL_ROOT>/references/compgen.md` §6; fix the function, or use `--skip-compgen` for external services. |
| Provenance | `<SKILL_ROOT>/references/fragment-schema.md`; model a positional enumeration as items, and give a child whose `source.command` equals its parent's a shared-help `source.section`. |

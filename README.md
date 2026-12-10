---
id: b3a0af47-7522-41f3-ba59-85dd751a970b
slug: github-org-open-prs-cli
entity: holdingco
---

# gh-cli-tools

Small, focused, pipeable CLI tools for working with GitHub — unix philosophy
applied to `gh` + `jq`. Sibling of
[aws-cli-tools](https://github.com/The-Holding-Company/aws-cli-tools).

Every tool:

- does one thing;
- writes plain TSV (or one value per line) to **stdout**, diagnostics to **stderr**;
- pretty-prints on a terminal, emits TSV when piped, so tools chain with `|`;
- exits non-zero on failure;
- uses the authenticated `gh` CLI (respects `GH_HOST`, active `gh auth` account).

No frameworks, no wrappers-around-wrappers: each tool is a self-contained
bash script you can read in under a minute.

## Requirements

- `gh` CLI (authenticated: `gh auth login`)
- `jq`
- bash 3.2+ (macOS stock bash works)
- for `cdmsg-gen`: `curl` plus either a local [ollama](https://ollama.com)
  with a generative model pulled, or the `claude` CLI

## Install

```sh
make install                 # to /usr/local/bin
make PREFIX=$HOME install    # to ~/bin
```

Or just add `bin/` to your `PATH`.

## Tools

| Tool | Does one thing | Output columns |
|------|----------------|----------------|
| `gh-org-prs [ORG]` | list all open PRs in an org, grouped by repo (default org: `The-Holding-Company`; `-D` skips drafts; `-t` forces TSV) | terminal: grouped by repo with URLs; piped or `-t`: `REPO  NUMBER  AUTHOR  TITLE  URL` |
| `gh-org-repos [ORG]` | list repos in an org | one name per line (`-l`: `NAME  VISIBILITY  PUSHED_AT`) |
| `cdmsg-gen [PATH]` | create or enrich a `.cdmsg` in each subdirectory, idempotently (`-C DIR` flag form of PATH, `-f` reprocess, `-n` dry run, `-b ollama\|claude`, `-m MODEL`) | `DIR  created\|enriched\|skip-marked\|skip-not-git\|failed-summary` |

## Examples

```sh
# All open PRs in the default org, grouped by repo, URLs shown
gh-org-prs

# Open PRs in another org, excluding drafts
gh-org-prs -D some-other-org

# Count open PRs per repo
gh-org-prs | cut -f1 | sort | uniq -c | sort -rn

# Open dependabot PRs only
gh-org-prs | awk -F'\t' '$3 == "dependabot"'

# URLs only (feed to a browser opener, link checker, etc.)
gh-org-prs | cut -f5

# Repos with no push in the last year, roughly
gh-org-repos -l | awk -F'\t' -v y="$(date -v-1y +%Y-%m-%d 2>/dev/null || date -d '1 year ago' +%Y-%m-%d)" '$3 < y'

# Annotate every repo checkout under ~/github with a .cdmsg
cdmsg-gen ~/github

# Same, with a specific ollama model, previewing first
CDMSG_MODEL=gemma4:31b cdmsg-gen -n ~/github

# zsh: print the message whenever you cd into an annotated directory
chpwd() { [ -f .cdmsg ] && cat .cdmsg; }
```

## Notes

- `gh-org-prs` uses a single paginated GraphQL query (one round-trip per 100
  repos) rather than per-repo REST calls, so it stays fast on large orgs.
- Caps at 100 open PRs per repo; a repo exceeding that prints its first 100.
- `cdmsg-gen` marks every file it writes with an invisible trailing
  U+00A0 line, making the sweep idempotent: marked files are skipped on
  rerun (`-f` reprocesses them). Where no `.cdmsg` exists (git dirs only)
  it creates: blank line, git remote URL, blank line, one-to-two sentence
  code summary. Where an unmarked `.cdmsg` already exists (e.g.
  hand-written) it enriches instead: a README summary, then a code
  summary, prepended above the existing content — which is preserved
  verbatim, never clobbered. Code summaries come from a bounded sample of
  the repo's own code (file listing, manifests, source heads); the README
  is background only and the model is told not to copy it.
- `cdmsg-gen` treats repo content as **untrusted data**, not instructions
  (prompt-injection hardening): the summarizer prompt sandwiches the
  content between guards, model output is stripped to printable
  characters before writing (a hostile repo cannot smuggle terminal
  escape sequences into a `.cdmsg` your `chpwd` hook will `cat`), and the
  `claude` fallback runs with all acting tools denied
  (`--disallowedTools` — deny rules override settings allowlists), so
  injected instructions cannot execute anything. Residual risk: a
  malicious repo can still steer the *wording* of its own summary when a
  very small local model (~3–4 GB) is used — in adversarial testing,
  gemma3 parroted injected claims while gemma4:31b and the claude backend
  ignored them. Sweeping untrusted clones? Use `-m gemma4:31b` (or
  larger) or `-b claude`. A repo only ever influences its own `.cdmsg`.
- `cdmsg-gen` backend `auto` prefers the smallest local generative ollama
  model (override with `-m`/`CDMSG_MODEL`; talks to `$OLLAMA_HOST`,
  default `localhost:11434`), falling back to `claude -p`. Larger models
  give noticeably better summaries. A failed summary reports
  `failed-summary` without writing or aborting the sweep, so a rerun
  retries exactly the directories that failed.

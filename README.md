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
```

## Notes

- `gh-org-prs` uses a single paginated GraphQL query (one round-trip per 100
  repos) rather than per-repo REST calls, so it stays fast on large orgs.
- Caps at 100 open PRs per repo; a repo exceeding that prints its first 100.

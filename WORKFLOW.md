# Project Workflow Guide

This is the single document that tells you **where you are and what to do next**
at every stage of the project. It is written to be followed step by step — you
can copy-paste the commands. When in doubt, come back here.

> **TL;DR — the daily loop**
> ```
> 1. git checkout main && git pull            # start from the latest
> 2. git checkout -b type/short-description    # branch for ONE task
> 3. ... write / edit a script in code/ ...    # do the work
> 4. Rscript code/00_master.R                  # run it, produce outputs
> 5. run the SAFETY CHECKS (section 9)         # never commit raw data
> 6. git add <specific paths>                  # stage only what you reviewed
> 7. git commit -m "type(scope): summary"      # Conventional Commit
> 8. git push -u origin HEAD                    # publish the branch
> 9. gh pr create                              # open a Pull Request
> 10. review it, then: gh pr merge --squash --delete-branch
> 11. git checkout main && git pull            # sync, ready for the next task
> ```

---

## 1. How Git tracks files in THIS repo (read this first)

A common misconception: *"any new file I create is invisible until I add it to
`.gitignore`."* **That is not how it works here.** Whether a file is tracked
depends on **where you put it**, because our `.gitignore` uses a *blocklist*
pattern: it ignores everything (`*`), then explicitly **un-ignores whole
folders**.

| Folder / file        | Tracked by Git? | Why                                             |
|----------------------|-----------------|-------------------------------------------------|
| `code/`              | ✅ Yes (auto)   | Un-ignored with `code/**`                        |
| `utils/`             | ✅ Yes (auto)   | Un-ignored with `utils/**`                       |
| `docs/`              | ✅ Yes (auto)   | Un-ignored with `docs/**`                        |
| `output/`            | ✅ Yes (auto)   | Un-ignored with `output/**` (you chose to share) |
| `data/` (any subfolder) | ❌ No        | Only the empty structure + `.gitkeep` is kept    |
| A loose file at the repo **root** | ❌ No | Root is ignored unless explicitly un-ignored     |

**What this means for you day to day:**

- Put a new script in `code/` → it is tracked automatically. Just commit it.
- Put raw data in `data/raw/` → it stays hidden **forever**, safely. Good.
- Create a new doc **at the repo root** (like this file) → it is *hidden* until
  someone adds a `!filename` line to `.gitignore`. (That is exactly why this
  guide needed `!WORKFLOW.md` added — a live example of the rule.)

> **Rule of thumb:** work inside `code/`, `utils/`, `docs/`, `output/` and Git
> "just works." Real data lives in `data/` and is never committed. New **root**
> files need a one-line `.gitignore` un-ignore.

To check what Git thinks about any file, ask it directly:
```bash
git check-ignore -v path/to/file      # prints a rule if the file is IGNORED
git status                            # shows tracked changes + untracked files
```

---

## 2. The reproducible pipeline (World Bank DIME layout)

Serious research repos separate the work into **numbered stages**, each reading
from one folder and writing to the next. Data flows **one direction** and raw
data is never modified. This is what makes the project reproducible and is the
structure recruiters at WB / UN / IDB expect.

```
code/00_master.R     # runs everything in order; sources renv + utils/
code/01_download.R   # calls survey_download()  ->  data/raw/        (immutable)
code/02_clean.R      # data/raw       ->  data/processed/   (tidy, janitor)
code/03_construct.R  # data/processed ->  data/final/       (indicators, analysis vars)
code/04_analyze.R    # data/final     ->  output/           (tables, figures)
```

**The data flow (never backwards):**
```
data/raw  ──►  data/processed  ──►  data/final  ──►  output/
(read-only)     (cleaned)          (analysis-ready)   (results)
```

Rules that keep it reproducible:

- **`data/raw/` is read-only.** Never edit or overwrite it. If you re-download,
  the `survey_download()` function in `utils/download_function.R` writes there.
- **Each stage writes a *new* folder.** `02_clean.R` reads `data/raw` and writes
  `data/processed`; it never edits raw. This way you can always re-run from the
  top.
- **`00_master.R` is the "run everything" button.** It sources your renv setup
  and `utils/`, then runs `01`→`04`. Anyone with the raw data can reproduce all
  outputs with one command.
- **Always use `here::here("data", "raw", ...)`** for paths (never `setwd()` to a
  hard-coded folder), so the code runs on any machine.

> The order of work is: **finish a stage → run it → check the output → commit it
> (via a branch + PR) → move to the next stage.** You don't need to build all
> five scripts at once. One stage = one branch = one PR is perfectly fine.

---

## 3. The daily development loop (the core answer)

This is the exact order of operations. Every task — cleaning data, adding a
figure, fixing a bug — follows the same 11 steps.

### Step 1 — Start from the latest `main`
```bash
git checkout main
git pull origin main
```
*Why:* you always branch from up-to-date code. **What good looks like:**
`Already up to date.` or a short list of pulled changes.

### Step 2 — Create a branch for ONE task
```bash
git checkout -b data/clean-enaho-employment
```
One branch = one focused task (see section 4 for naming). **What good looks
like:** `Switched to a new branch '...'`.

### Step 3 — Do the work
Write or edit your script in `code/`. Keep the change focused on this one task.

### Step 4 — Run it and produce outputs
```bash
Rscript code/00_master.R      # or run the single stage you're working on
```
*Why:* you commit **working** code. Check the tables/figures in `output/` look
right before going further.

### Step 5 — SAFETY CHECKS (never skip — see section 9)
```bash
git status                                   # what changed?
git add -n .                                 # DRY RUN: what WOULD be staged?
git ls-files data/ | grep -v '.gitkeep'      # must print NOTHING (no data leak)
```
If the last command prints any real data file — **stop** and fix `.gitignore`
before continuing.

### Step 6 — Stage only what you reviewed
```bash
git add code/02_clean.R output/employment_gap.png
```
*Why:* prefer **explicit paths** over `git add -A`. You stage exactly what you
looked at, so nothing sneaks in.

### Step 7 — Commit with a Conventional message
```bash
git commit -m "feat(clean): tidy ENAHO employment module, 2017-2024"
```
(See section 5 for the format.)

### Step 8 — Push the branch
```bash
git push -u origin HEAD
```
*Why:* publishes your branch to GitHub. **What good looks like:** a link to
"create a pull request".

### Step 9 — Open a Pull Request
```bash
gh pr create --fill        # opens a PR using our template; edit the description
```
Fill in the template honestly (section 7).

### Step 10 — Review, then merge
Read your own diff on GitHub as if reviewing a colleague (section 7 checklist).
When satisfied:
```bash
gh pr merge --squash --delete-branch
```
*Why `--squash`:* collapses the branch into one clean commit on `main`.
*Why `--delete-branch`:* keeps the repo tidy.

### Step 11 — Sync and go again
```bash
git checkout main
git pull origin main
```
You're back to a clean `main` with your work merged. Start the next task at
Step 1.

---

## 4. Branching model & naming

We use **GitHub Flow**: `main` is always working; every task happens on a
**short-lived branch** that gets merged via a PR and then deleted. Even solo,
this simulates a real team and produces a clean, reviewable history.

**Branch name = `type/short-description`** (lowercase, hyphens):

| Type        | Use for                                   | Example                          |
|-------------|-------------------------------------------|----------------------------------|
| `feat/`     | a new capability / analysis               | `feat/subgroup-gap-index`        |
| `fix/`      | fixing a bug                              | `fix/missing-weights-2020`       |
| `data/`     | a data-pipeline stage                     | `data/clean-enaho-employment`    |
| `docs/`     | documentation only                        | `docs/add-methodology`           |
| `refactor/` | restructuring code, same behavior         | `refactor/extract-plot-helpers`  |
| `chore/`    | tooling, renv, config                     | `chore/pin-renv-lock`            |

- **When to branch:** at the start of every task, before writing code.
- **Keep branches small:** one topic each. Easier to review, easier to undo.
- **When to merge:** once the task works, is reviewed, and passes safety checks.

---

## 5. Commit messages (Conventional Commits)

Format:
```
type(scope): short summary in the imperative

optional body: what changed and WHY (wrap ~72 chars).
optional footer: Closes #12
```

**Types:** `feat`, `fix`, `docs`, `refactor`, `chore`, `test`, `style`.
**Scopes for this project:** `download`, `clean`, `construct`, `analyze`,
`renv`, `docs`.

**Good:**
```
feat(analyze): add gender purchasing-power gap by region figure
fix(clean): drop duplicate household IDs in 2019 module
docs(readme): correct script folder path
```

**Bad (and why):**
```
update            # update what?
stuff             # meaningless
Fixed the thing and also changed plots and renamed vars   # too many things at once
```

Rules: one logical change per commit; imperative mood ("add", not "added");
summary under ~50 chars; use a body when the *why* isn't obvious from the
summary.

---

## 6. Pull Requests

A **Pull Request (PR)** proposes merging your branch into `main`. Even working
solo, opening a PR:
- gives you a moment to **review your own diff** before it becomes permanent,
- documents *why* each change was made (great for recruiters reading history),
- simulates the collaborative review process real orgs use.

**Open one:**
```bash
gh pr create --fill          # uses .github/PULL_REQUEST_TEMPLATE.md
```

**Write a strong PR** (the template prompts all of this):
- **Summary** — one sentence on what this does.
- **Motivation** — *why* (link the issue: `Closes #7`).
- **Changes** — bullet list of what you touched.
- **How tested** — what you ran (`Rscript code/00_master.R`) and what you saw.
- **Outputs** — paste/attach the new figure or table if visual.
- **Data-safety checklist** — confirm no raw data was committed.

**Self-review checklist before merging:**
- [ ] I read the full diff on GitHub, file by file.
- [ ] Only files I intended are changed.
- [ ] `git ls-files data/` shows no real data (only `.gitkeep`).
- [ ] The code runs top-to-bottom without manual steps.
- [ ] Commit messages follow the convention.

**Merge:**
```bash
gh pr merge --squash --delete-branch
```

---

## 7. Issues

An **Issue** is a tracked to-do or bug. Use them to plan work *before* you
branch — the issue says *what/why*, the branch+PR delivers it.

- **When to open one:** any task worth remembering — "clean the education
  module", "gap estimate looks wrong for 2020", "add regional map".
- **How to write it:** objective, inputs needed, expected output, and
  acceptance criteria (how you'll know it's done). Use the templates in
  `.github/ISSUE_TEMPLATE/`.
- **Link it:** put `Closes #7` in the PR description so merging the PR
  auto-closes the issue.

Flow: **Issue #7 → branch `data/clean-education` → PR "Closes #7" → merge →
issue auto-closes.**

---

## 8. Using borrowed or external code (provenance & licensing)

Reusing code is normal and professional — *as long as you attribute it and
check the license.* This protects you and signals integrity to reviewers.

**Copying one line or a small snippet:**
Add an inline comment right above it:
```r
# Source: https://stackoverflow.com/a/12345 (CC BY-SA 4.0), accessed 2026-07-23
weighted_median <- function(x, w) { ... }
```

**Copying a whole function or file:**
Put an attribution header at the top of the file:
```r
# -----------------------------------------------------------------------------
# Adapted from: <project / author / URL>
# License: MIT (compatible with this repo's MIT license)
# Modifications: renamed vars, added weighting, adjusted for ENAHO structure
# -----------------------------------------------------------------------------
```
Then **disclose it in the commit/PR** ("adapts X from Y under MIT").

**License check:** this repo is MIT. You can safely reuse MIT / BSD / Apache-2.0
/ CC0 code with attribution. Be careful with GPL (copyleft) — ask before
including it. Never paste code with no license or an unknown source into a
public repo.

**AI-assisted code:** your `README.md` already discloses AI use — keep that
practice. When AI writes a non-trivial function, review and test it, and note it
in the PR.

---

## 9. Safe-fail: never commit sensitive data

This is the guardrail that lets you work without fear. Run these **before every
push**. Think of it as a pre-flight checklist.

```bash
# 1) What is changed / untracked?
git status

# 2) DRY RUN — what WOULD be staged? (nothing is added)
git add -n .

# 3) THE KEY CHECK — is any real data about to be tracked?
git ls-files data/ | grep -v '.gitkeep'      # must print NOTHING

# 4) Review what is actually staged, with sizes
git diff --cached --stat

# 5) Spot-check a specific sensitive file is ignored
git check-ignore -v data/raw/some_file.dta   # should print an ignore rule

# 6) Guard against a huge file sneaking in (>5 MB staged)
git diff --cached --name-only | xargs -I{} du -h {} 2>/dev/null | sort -h | tail

# 7) Quick secret scan of what you're committing
git diff --cached | grep -iE 'password|token|api[_-]?key|secret' || echo "no secrets found"
```

**Golden rules:**
- Prefer `git add <path>` over `git add -A`. Stage what you reviewed.
- If check #3 ever prints a data file, **stop** — do not push. Fix `.gitignore`,
  then `git rm --cached <file>` to un-stage it.
- Raw data (`.dta`, survey microdata) **never** leaves your machine.

---

## 10. Troubleshooting / undo

| Situation | Fix |
|-----------|-----|
| Staged a file by mistake (not committed) | `git restore --staged <file>` |
| Want to discard local edits to a file | `git restore <file>` |
| Committed but **not pushed**, want to undo last commit (keep changes) | `git reset --soft HEAD~1` |
| Committed a data file by accident (not pushed) | `git rm --cached <file>` then fix `.gitignore`, re-commit |
| Your branch is behind `main` | `git fetch origin && git rebase origin/main` |
| Merge conflict during rebase | edit the conflicted files, `git add <file>`, `git rebase --continue` |
| Pushed something sensitive | tell a maintainer immediately; it may need history rewrite + secret rotation — don't just delete the file in a new commit |

> **If you're unsure, stop before pushing.** Local mistakes are cheap to fix;
> a pushed public mistake is not.

---

## 11. Git & GitHub CLI reference (what to use, when)

Two tools, two jobs:
- **`git`** = version control **on your machine** (branches, commits, history).
- **`gh`** (GitHub CLI) = talking to **GitHub** from the terminal (PRs, issues),
  so you never have to leave the keyboard for the website.

Everything below is grouped by *when* in the workflow you reach for it. The
golden habit: **look before you leap** — run the "inspect" commands constantly,
before and after every change.

### 11.0 One-time setup (per machine)
| Command | When to use |
|---------|-------------|
| `git clone <url>` | Get the repo onto a new machine |
| `git config --global user.name "Brayan Mora"` | Set your commit name (once) |
| `git config --global user.email "you@email.com"` | Set your commit email (once) |
| `gh auth login` | Authenticate `gh` with GitHub (once) |
| `gh auth status` | Confirm you're logged in / which account |
| *(in R)* `renv::restore()` | Install the exact package versions from `renv.lock` |

### 11.1 Look before you leap — inspect state (use constantly)
| Command | When to use / what it tells you |
|---------|-------------|
| `git status` | What's changed, staged, or untracked — your main dashboard |
| `git status -s` | Same, short one-line-per-file form |
| `git branch --show-current` | "Which branch am I on right now?" |
| `git branch` | List local branches (`*` marks current) |
| `git log --oneline -5` | Last 5 commits, compact |
| `git log --oneline --graph --all` | Visual tree of all branches |
| `git diff` | Unstaged changes (what you haven't `add`ed yet) |
| `git diff --cached` | Staged changes (what the next commit will contain) |
| `git diff main...HEAD` | Everything your branch changes vs. `main` (the PR preview) |
| `git check-ignore -v <file>` | Is this file ignored? Prints the rule if so |
| `git remote -v` | Which GitHub repo `origin` points to |
| `gh pr status` | State of your PRs (open/checks/review) |

### 11.2 Start a task
| Command | When to use |
|---------|-------------|
| `git checkout main` | Move to `main` before branching |
| `git pull origin main` | Get the latest before you branch off |
| `git checkout -b type/short-desc` | Create + switch to a new task branch |
| `git switch type/short-desc` | Switch to an existing branch (newer alias) |

### 11.3 Save your work (stage → commit)
| Command | When to use |
|---------|-------------|
| `git add <path>` | Stage a **specific** file you reviewed (preferred) |
| `git add -n .` | **Dry run**: show what *would* be staged, change nothing |
| `git add -p` | Stage change-by-change (review each "hunk") — great for care |
| `git commit -m "type(scope): summary"` | Record staged changes with a message |
| `git commit` | Open an editor to write a summary **+ body** (for the "why") |
| `git commit --amend` | Fix the **last** commit (message or files) — only if **not pushed** |
| `git restore --staged <file>` | Un-stage a file (you added it by mistake) |

### 11.4 Share it (push)
| Command | When to use |
|---------|-------------|
| `git push -u origin HEAD` | First push of a new branch (sets up tracking) |
| `git push` | Every push after that on the same branch |
| `git push --force-with-lease` | After a rebase, to update your branch **safely** (never plain `--force`) |

### 11.5 Pull Requests with `gh`
| Command | When to use |
|---------|-------------|
| `gh pr create --fill` | Open a PR, prefilled from your commits + our template |
| `gh pr create --web` | Open the PR draft in the browser instead |
| `gh pr view` | See the current branch's PR in the terminal |
| `gh pr view --web` | Open it on GitHub (to read the diff, review) |
| `gh pr diff` | Read the full PR diff in the terminal |
| `gh pr checks` | See if CI / checks passed |
| `gh pr list` | List open PRs |
| `gh pr merge --squash --delete-branch` | Merge (one clean commit) + tidy up |
| `gh pr comment -b "note"` | Add a comment (e.g. your self-review notes) |

### 11.6 Issues with `gh`
| Command | When to use |
|---------|-------------|
| `gh issue create` | Plan a task/bug before you branch (uses our templates) |
| `gh issue list` | See your open to-dos |
| `gh issue view <n>` | Read issue #n |
| `gh issue develop <n> --checkout` | Create + switch to a branch **for** issue #n |
| `gh issue close <n>` | Close it (or let a merged PR with `Closes #n` do it) |

### 11.7 Stay up to date (sync your branch with `main`)
| Command | When to use |
|---------|-------------|
| `git fetch origin` | Download latest from GitHub **without** changing your files |
| `git rebase origin/main` | Replay your commits on top of the latest `main` (preferred for feature branches — keeps history linear) |
| `git pull --rebase origin main` | Fetch + rebase in one step |
| *(after rebase)* `git push --force-with-lease` | Update your pushed branch |

> Prefer **rebase** over `merge` for updating a *feature* branch: it keeps a
> clean, linear history. Use plain `git pull` (merge) only on `main`.

### 11.8 Inspect history & authorship
| Command | When to use |
|---------|-------------|
| `git show <sha>` | See exactly what one commit changed |
| `git log --oneline -- <file>` | History of a single file |
| `git blame <file>` | Who/what commit last touched each line |

### 11.9 Undo & rescue (see also §10)
| Command | When to use |
|---------|-------------|
| `git restore <file>` | Throw away unstaged edits to a file |
| `git restore --staged <file>` | Un-stage (keep the edits) |
| `git reset --soft HEAD~1` | Undo last **unpushed** commit, keep changes staged |
| `git rm --cached <file>` | Stop tracking a file (e.g. data slipped in) but keep it on disk |
| `git revert <sha>` | Undo a commit that's **already pushed** (adds a new "undo" commit — safe) |
| `git stash` / `git stash pop` | Shelve half-done work to switch tasks, then bring it back |

### 11.10 Cleanup
| Command | When to use |
|---------|-------------|
| `git branch -d type/name` | Delete a merged local branch |
| `git branch -D type/name` | Force-delete an unmerged branch (discard it) |
| `git fetch --prune` | Remove local refs to branches deleted on GitHub |

### 11.11 The whole loop, condensed
```bash
git checkout main && git pull origin main      # 1. start fresh
git checkout -b data/clean-education           # 2. branch
# ...edit code/02_clean.R...                    # 3. work
Rscript code/00_master.R                        # 4. run
git status && git add -n .                      # 5. SAFETY: inspect
git ls-files data/ | grep -v '.gitkeep'         #    must be empty
git add code/02_clean.R                          # 6. stage what you saw
git commit -m "data(clean): tidy education module"  # 7. commit
git push -u origin HEAD                           # 8. push
gh pr create --fill                              # 9. open PR
gh pr view --web                                 # 10. review your own diff
gh pr merge --squash --delete-branch             # 11. merge + tidy
git checkout main && git pull origin main        # 12. sync, repeat
```

---

*See `CONTRIBUTING.md` for the short version of these rules, and `README.md`
for the project overview. Keep personal, informal notes in `NOTES.md` (which is
git-ignored and stays only on your machine).*

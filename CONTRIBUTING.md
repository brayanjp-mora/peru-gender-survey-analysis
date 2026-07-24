# Contributing

This repository follows a structured, reproducible workflow. The full guide —
including copy-paste commands and safety checks — is in
**[`WORKFLOW.md`](WORKFLOW.md)**. This page is the short version.

## The contract

1. **Branch per task.** Never commit directly to `main`. Create a short-lived
   branch named `type/short-description` (`feat/`, `fix/`, `data/`, `docs/`,
   `refactor/`, `chore/`).
2. **Conventional Commits.** Messages follow `type(scope): summary`
   (e.g. `feat(clean): tidy ENAHO employment module`).
3. **Pull Requests.** Merge every branch through a PR using the template. Review
   your own diff before merging; squash-merge and delete the branch.
4. **Never commit sensitive data.** Raw survey microdata lives in `data/` and is
   never committed. Run the safety checks in `WORKFLOW.md` §9 before every push:
   ```bash
   git ls-files data/ | grep -v '.gitkeep'   # must print nothing
   ```
5. **Attribute borrowed code.** Cite the source and license inline (snippets) or
   in a header block (whole files); disclose it in the PR. See `WORKFLOW.md` §8.

## The pipeline

Work flows one direction and raw data is never modified:

```
data/raw  ──►  data/processed  ──►  data/final  ──►  output/
code/01_download → code/02_clean → code/03_construct → code/04_analyze
```

Reproduce everything with `Rscript code/00_master.R`.

## Reproducibility (renv)

Package versions are pinned in `renv.lock`. After cloning, run
`renv::restore()` in R to install the exact environment. Commit `renv.lock`
when you add or update packages; never commit `renv/library/`.

# GaitFit Development & Release Workflow

This document defines GaitFit's branching strategy, local developer guardrails, automated CI checks, and GitHub branch protection rulesets.

---

## 1. Branch Strategy

| Branch | Role | Branched From | Merged Into | Merge Strategy |
| :--- | :--- | :--- | :--- | :--- |
| **`main`** | Always-releasable production code (`vX.Y.Z`) | — | — | Protected (PR only) |
| **`dev`** | Active integration branch for the next release | `main` | `main` | **Create a Merge Commit** into `main` |
| **`feat/<slug>`** | New features | `dev` | `dev` | **Squash and Merge** |
| **`fix/<slug>`** | Bug fixes | `dev` | `dev` | **Squash and Merge** |
| **`refactor/<slug>`**, **`docs/<slug>`**, **`chore/<slug>`** | Non-functional improvements, docs, CI/tooling | `dev` | `dev` | **Squash and Merge** |
| **`hotfix/<slug>`** | Urgent production fix | `main` | `main` (then back-merge to `dev`) | **Squash and Merge** into `main` |

> **Why Merge Commit for `dev -> main`?**
> Squashing `dev` into `main` rewrites commit SHAs and causes recurring merge conflicts on the next release. Use **Squash and Merge** for `feat/* -> dev`, and **Create a Merge Commit** for `dev -> main`.

---

## 2. First-Time Local Setup

Run once after cloning the repository:

```bash
./scripts/setup-git-flow.sh
```

This enables `.githooks/` automatically via `git config core.hooksPath .githooks`:
- **`pre-commit`**: Blocks direct commits onto `main` and runs `./scripts/presubmit.sh --fast` (strict `swift-format` lint + security & plist static audit).
- **`commit-msg`**: Enforces Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`, `ci:`, `perf:`, `style:`, `build:`).
- **`pre-push`**: Blocks direct pushes to `main` and runs unit tests before pushing to `dev`, `release/*`, or `hotfix/*`.

---

## 3. Day-to-Day Workflows

### Feature or Bug Fix
```bash
# 1. Start from latest dev
git checkout dev
git pull origin dev
git checkout -b feat/my-feature   # or fix/my-bug

# 2. Develop & commit (pre-commit + commit-msg hooks run automatically)
git add -A
git commit -m "feat(quick): add custom preset editor"

# 3. Run full local verification before opening a PR
./scripts/presubmit.sh

# 4. Push branch and open a Pull Request into dev
git push -u origin feat/my-feature
```

### Releasing `dev` into `main`
```bash
# 1. Ensure dev is green locally (including E2E UI regression tests)
git checkout dev
git pull origin dev
./scripts/presubmit.sh --ui-tests

# 2. Open a Pull Request on GitHub: dev -> main
#    Wait for all 3 required CI checks to pass:
#      - Lint & Security
#      - Unit Tests
#      - E2E UI Tests
#    Merge using "Create a Merge Commit".

# 3. Tag the release on main (triggers .github/workflows/release.yml)
git checkout main
git pull origin main
git tag -a v2.0.0 -m "Release v2.0.0"
git push origin v2.0.0
```

### Urgent Production Hotfix
```bash
# 1. Branch from main
git checkout main
git pull origin main
git checkout -b hotfix/fix-critical-crash

# 2. Fix, test, commit, push, and open PR hotfix/fix-critical-crash -> main
./scripts/presubmit.sh --ui-tests
git push -u origin hotfix/fix-critical-crash

# 3. After merging into main, back-merge main into dev
git checkout dev
git pull origin dev
git merge origin/main
git push origin dev
```

---

## 4. Automated CI Checks (`.github/workflows/ci.yml`)

| Check Name | Triggered On | Command |
| :--- | :--- | :--- |
| **`Lint & Security`** | All pushes & PRs to `dev` and `main` | `./scripts/presubmit.sh --fast` |
| **`Unit Tests`** | All pushes & PRs to `dev` and `main` | `./scripts/presubmit.sh --skip-lint --unit-only` (`GaitFitTests`) |
| **`E2E UI Tests`** | PRs targeting `main`, pushes to `main`, and manual runs | `./scripts/presubmit.sh --skip-lint --ui-only` (`GaitFitUITests`) |

Failed test runs automatically upload `.xcresult` bundles as GitHub Actions artifacts (retained for 7 days).

---

## 5. Activating GitHub Rulesets (Hard Server-Side Merge Gate)

Ready-to-import Ruleset definitions are checked into `.github/rulesets/`:
- `.github/rulesets/protect-main.json` — Blocks direct pushes/force-pushes/deletion on `main`, requires a PR, requires branch to be up to date, and requires **`Lint & Security`**, **`Unit Tests`**, and **`E2E UI Tests`** to pass.
- `.github/rulesets/protect-dev.json` — Protects `dev`, requires a PR, and requires **`Lint & Security`** and **`Unit Tests`** to pass.

### Import in GitHub UI (2 minutes)
1. Push your `dev` branch and open your first PR so GitHub registers the workflow check names (`Lint & Security`, `Unit Tests`, `E2E UI Tests`).
2. Go to **GitHub Repo → Settings → Rules → Rulesets**.
3. Click **New ruleset → Import a ruleset** and upload:
   - `.github/rulesets/protect-main.json`
   - `.github/rulesets/protect-dev.json`
4. Confirm **Enforcement status** is set to **Active** and click **Create**.

> **Note for Solo vs. Team Maintainers**: `required_approving_review_count` is set to `0` so a solo maintainer can merge their own PR once all CI checks pass (GitHub does not allow self-approval). When collaborators join, raise `required_approving_review_count` to `1` and enable `require_code_owner_review`.

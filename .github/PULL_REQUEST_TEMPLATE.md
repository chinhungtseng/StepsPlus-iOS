## Summary
<!-- Briefly describe what this PR changes and why. -->

## Type of Change
- [ ] `feat`: New feature
- [ ] `fix`: Bug fix
- [ ] `refactor`: Code refactoring (no behavior change)
- [ ] `test`: Adding or updating tests
- [ ] `docs`: Documentation only
- [ ] `chore` / `ci`: Tooling, build, or workflow updates

## Target Branch Check
- [ ] Merging feature/fix into `dev` (use **Squash and Merge**)
- [ ] Release PR from `dev` into `main` (use **Create a Merge Commit**)
- [ ] Urgent `hotfix/*` into `main` (remember to back-merge `main` into `dev` after)

## Verification & Testing
- [ ] `./scripts/presubmit.sh --fast` passed (strict `swift-format` lint + security/plist audit)
- [ ] `./scripts/presubmit.sh` passed (`GaitFitTests` unit tests)
- [ ] `./scripts/presubmit.sh --ui-tests` passed (`GaitFitUITests` E2E regression — required before `main`)
- [ ] Verified in iOS Simulator (Light & Dark themes if UI changed)

## Screenshots (if UI changed)
<!-- Attach Light & Dark mode screenshots here if applicable. -->

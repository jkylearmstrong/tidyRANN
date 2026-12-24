# Repository rulesets

Two GitHub rulesets protect `main` and the release tags. They are kept here so they can be reviewed like code. GitHub does not read this folder by itself, so import them once, and apply any change you make here.

| File | Applies to | What it does |
|---|---|---|
| `main-branch.json` | `main` | Changes need a pull request, but no approval, because owners cannot approve their own. The checks below must pass. Force pushes and deleting the branch are blocked. Repository admins can bypass these rules. |
| `release-tags.json` | tags matching `v*` | New tags can be pushed. Moving or deleting one is blocked for everyone. |

## Required checks

- `secret-scan`
- `ubuntu-latest (release)`
- `ubuntu-latest (oldrel-1)`
- `ubuntu-latest (oldrel-4)`
- `windows-latest (release)`
- `test-coverage`
- `format-check`
- `pkgdown`

Some checks run but are not required: R devel, because a change in R itself can break it; the other older R versions; and Codecov.

macOS is checked once a week, and on demand, by `macos-check.yaml`. GitHub often has no macOS runner free and then cancels the job, which would mark every other check in the same workflow run as failed.

If you rename a job, or change the list of R versions, update the names here and apply the ruleset again. Otherwise pull requests wait for a check that no longer exists.

## Applying them

To add a ruleset for the first time, open **Settings > Rules > Rulesets**, choose **New ruleset > Import a ruleset**, pick the JSON file, and click **Create**.

To change one that exists, find its id with `gh api repos/jkylearmstrong/tidyRANN/rulesets`, and then run:

```sh
gh api -X PUT repos/jkylearmstrong/tidyRANN/rulesets/<id> --input .github/rulesets/main-branch.json
```

# Pushing city generation and large assets

Git sends the objects needed for **all outgoing commits** together. Several small commits can still exceed [GitHub's push limit](https://docs.github.com/en/repositories/creating-and-managing-repositories/repository-limits). Aim for 500 MiB or less per transfer. Keep each transfer below 1 GiB.

## Enable the check

The [pre-push hook](../.githooks/pre-push) requires Python 3 and Git. Each clone needs local setup. Check for existing hooks first.

```sh
git config --show-origin --get core.hooksPath
git rev-parse --git-path hooks
```

If the first command prints nothing and the hooks directory contains only samples, enable the tracked hook from the repository root.

```sh
git config --local core.hooksPath .githooks
```

If hooks are already active, keep them and use the manual check below. A future LFS installation needs both checks to receive the full pre-push input. Verify the integration before relying on it.

The hook warns on new files at 50 MiB and blocks files above 100 MiB, even if a later commit removes them. At 500 MiB of raw objects it measures a local thin pack. It warns at 500 MiB packed and stops at 1 GiB. Compression and server negotiation can change the actual size. For new branches the hook estimates shared history from the named remote's local tracking refs, so fetch first.

## Prepare a batch

1. Run `git status --short -uall`, `git diff --cached --stat` and `git fetch origin`. Inspect the outgoing log. Preserve other work in progress. Stage only the intended paths.
2. Group each playable change with its required resources, metadata, registrations and tests. Keep GLBs with their `.import` files, script UIDs, referenced `.res` plans and baked scenes. Keep the game loadable at each step.
3. Split Richmond review evidence by district, street or study. Keep required views, ledgers and references. Generate scratch images and exports under ignored `temp/` or `builds/`. Check `git check-ignore -v PATH` and `git ls-files -- PATH` before assuming an output is excluded. Ignore rules do not untrack existing files.
4. Inspect the staged diff, run the relevant Godot checks and commit. Check the whole outgoing range before generating another batch.

## Send one batch

For an authorized push to `main`, confirm the fetched tip is an ancestor and review the range. Replace `HEAD` with the next complete commit ID in **each** command if multiple batches are waiting.

```sh
git fetch origin
git merge-base --is-ancestor origin/main HEAD
git log --oneline origin/main..HEAD
python3 .githooks/pre-push --check origin/main HEAD
```

Stop if the ancestry check or guard fails. When the range is ready, push just that tip.

```sh
git push origin HEAD:refs/heads/main
git rev-parse HEAD
git ls-remote --exit-code origin refs/heads/main
```

Compare the two hashes before continuing. If the connection drops, check the remote before retrying. If the remote moved unexpectedly, fetch and inspect. Never force-push a batch.

For an oversized unpublished commit, first save a local recovery ref and a separate snapshot of staged, unstaged and untracked work. Split only unpublished history using an isolated index or worktree. Compare the original and replacement tree IDs with `git rev-parse OLD^{tree} NEW^{tree}`. Keep recovery refs private and retain them through verification.

## Asset storage

Keep editable originals and existing resource paths. Exact duplicates already share a Git blob. Check all consumers before consolidating paths. Treat generated scenes and evidence as required until their dependencies and retention needs have been checked.

For future large GLB, FBX, Blender, binary scene, texture or audio changes, assess individual high-volume paths first. Check the owner's [usage](https://github.com/settings/billing/usage), bandwidth, [budgets](https://github.com/settings/billing/budgets) and [LFS billing terms](https://docs.github.com/en/billing/concepts/product-billing/git-lfs). Count each distinct revision at full size and include downloads by developers and CI. If usage or budget is unknown, defer uploads. Obtain approval before incurring costs or migrating assets. Test a fresh checkout and Godot import before wider adoption. Published history requires separate explicit approval to migrate.

# Concurrency: one run per branch

In `.github/workflows/pipeline-lab-03.yml`:

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}
```

**What happened.** I pushed `727a399` (the cache key fix) and, 27 s later, `e180bce` (the QA
scenarios) to `lab-03`. Same workflow, same ref, so one group:

- cancelled: [run 50413944843](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50413944843)
  for `727a399`. The unit tests had passed; `build and push` was cancelled 12 s in, before the
  Build step started, so nothing was pushed and QA never ran.
- the run that replaced it: [run 50414000794](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50414000794)
  for `e180bce`, green end to end.

**Why cancelling that one was safe.** `e180bce` is the child of `727a399`, so the newer run tests
everything the older one would have. On a branch nothing reads the older result. Even a run
cancelled halfway through `docker push` would only leave unreferenced layers or an extra
`sha-` tag in GHCR. `published.txt` comes only from the job after QA, which a cancelled run
never reaches.

**Where it would not be safe:** on `main`, once a later lab deploys from it. A deploy cancelled
halfway leaves an environment between two versions. That is why the expression is false for
`refs/heads/main`: there the new run waits for the old one instead of killing it.

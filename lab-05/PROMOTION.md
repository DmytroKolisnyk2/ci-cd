# Promotion: one digest, two environments

The image was built once and deployed twice, by digest:
`build and push` → `resolve the digest` → `edge` → `integration` → `prod` (after my approval).

## The digest

```
ghcr.io/dmytrokolisnyk2/catshop-lab-05@sha256:0ac31706aa7f829a269b446dc354bf45adba2b3e945e09314db7e18014beac01
```

Built from `4fadfef` (the merge of pull request #5). It is decided in the
`resolve the digest` job of `.github/workflows/lab-05.yml`, at
`image="${GIVEN:-$REPO@$BUILT}"`, where `BUILT` is the `digest` output of
`docker/build-push-action` in `build and push`. Both deploy jobs receive it as
`needs.resolve.outputs.image`; neither builds, and neither pulls by tag.

## The two deployments (from the Environments page)

| environment | URL | state |
|---|---|---|
| integration | https://grizik.tech/DmytroKolisnyk2/integration/ | Active, deployed by lab 5 #3 |
| prod | https://grizik.tech/DmytroKolisnyk2/prod/ | Active, deployed by lab 5 #3, after review |

All deployments: https://github.com/DmytroKolisnyk2/ci-cd/deployments

## The run that put them there

[lab 5 #3, run 50496187132](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50496187132),
on the push of `4fadfef` to `main`. Attempt 1 built, resolved and applied
`edge`, then `integration` failed before Terraform started
(`curl: (28) Failed to connect to grizik.tech port 443 after 134096 ms` in the
certificate step). Attempt 2 re-ran the failed jobs with the same digest:
`integration` deployed in 48 s, `prod` waited for review, I approved it, and it
deployed in 50 s.

## What each one says about itself

```
$ curl https://grizik.tech/dmytrokolisnyk2/integration/version
{"digest":"ghcr.io/dmytrokolisnyk2/catshop-lab-05@sha256:0ac31706…beac01","env":"integration","sha":"4fadfefa0c8d…"}
$ curl https://grizik.tech/dmytrokolisnyk2/prod/version
{"digest":"ghcr.io/dmytrokolisnyk2/catshop-lab-05@sha256:0ac31706…beac01","env":"prod","sha":"4fadfefa0c8d…"}

integration /ready  config 8dd361f0aefa8f14 · secret d0f2ee45790a · greeting "meow from integration" · log_level debug · cats_per_page 5
prod        /ready  config c6cb9f18fa4f368e · secret b2d31c0db424 · greeting "purr from prod"        · log_level info  · cats_per_page 3
```

Same bytes, different configuration: the digests match and the hashes do not.

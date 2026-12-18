# Cache: cold vs warm

Two stores, both in `.github/workflows/_build-and-test.yml`:

- **dependencies:** `actions/cache` on `~/.cache/pip`, key
  `pip-<OS>-py<version>-<hashFiles(<context>/requirements*.txt)>`, `restore-keys` `pip-<OS>-py<version>-`
- **layers:** BuildKit `cache-from` / `cache-to: type=gha,scope=catshop-lab-03,mode=max`

| run | caches | whole run | Build step | build and push job | pip cache | pip install |
|---|---|---|---|---|---|---|
| [cold](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50412457477) | both empty, first run on the branch | 194 s | 89 s | 121 s | `Cache not found`, then saved 8.7 MB | 6 s |
| [warm](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50414000794) | both filled | 108 s | 8 s | 32 s | exact hit, 8.7 MB restored | 6 s |

**Saving: 86 s on the whole run** (194 s → 108 s, 44% faster), and 81 s of it is the Build step
(89 s → 8 s). The layer cache did the work: the base image and the `pip install` layer came back
from the cache instead of being rebuilt.

The pip cache saved nothing: `pip install` took 6 s in both runs, because three wheel-only
packages download as fast as the 8.7 MB cache restores. It would pay off with a dependency that
has to compile.

The warm run is commit `e180bce`, which only adds files under `qa/`. `.dockerignore` keeps `qa/`
out of the build context, so the image inputs are the same as in the cold run.

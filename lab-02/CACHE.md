# Cache: cold vs warm

Two caches in `.github/workflows/publish-lab-02.yml`:

- **dependencies:** `actions/setup-python` with `cache: pip`, keyed on `lab-02/requirements*.txt`
- **layers:** BuildKit `cache-from` / `cache-to: type=gha,scope=lab-02,mode=max`

| run | when | test job | `pip install` | Build step | build-and-publish job |
|---|---|---|---|---|---|
| [cold](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50389294087) | first run, both caches empty | 12 s | 4 s | 80 s | 110 s (push failed with 403) |
| [warm](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50389842342) | next push, both caches filled | 20 s | 4 s | 10 s | 37 s |

The layer cache did the work: the Build step went from 80 s to 10 s, because the base image pull
and the `pip install` layer came back from the cache instead of being rebuilt.

The pip cache bought nothing here. Three small wheel-only dependencies install in 4 s either way,
and restoring the cache added about 4 s to `setup-python`, so the test job got slower. It would
pay off with a larger or compiled dependency set.

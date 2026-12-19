# Three questions, asked of the course platform

Asked at `https://grizik.tech/obs/api/v1/query` at **2026-12-19 16:29:14 UTC**, right after
seven minutes of traffic through the public URL (196 rounds of a curl loop,
below). Every rate is over `[5m]`, so every answer describes the last five
minutes of that traffic.

What the traffic was, per round, about once a second:

- **integration:** `/cats`, `/cats?page=2`, `/visits`, `/health`, `/whoami`, `/ready`, `/visits`,
  and `/fail` every fifth round. Busy, heavy on the database, failing on purpose.
- **prod:** `/cats`, `/health`, `/whoami`, and `/visits` every third round. Light, no failures.

Both environments run the same image
(`sha256:79dc31059ed952df6217edb36acb76e525cbc07a259208fc8307028fdf174123`), two copies each.
The platform also counts its own scrapes: `/metrics` is a route like any other, two requests a
minute per copy.

Every query sums over `copy`. There are two copies per environment, and a rate per copy is half
an answer.

## 1. Error rate, by environment

```promql
(
  sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2", status=~"5.."}[5m]))
  or
  sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2"}[5m])) * 0
)
/
sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2"}[5m]))
```

```
env=integration  0.0264   (2.6 % of requests answered 5xx)
env=prod         0
```

The `or ... * 0` is there because prod has never answered a 5xx, so it has no series with
`status=~"5.."` at all. Without it, prod is missing from the answer instead of being zero, and
"missing" is easy to read as "fine" when it might mean "not scraped". Counting from
`app_errors_total` gives the same 0.0264 for integration and the same empty row for prod, for the
same reason: a labelled counter has no series until it is first incremented.

The 2.6 % is what I put there: one `/fail` every fifth round of about seven requests, thinned a
little by the scrapes. Expected 1 / 36 = 2.8 %; measured 2.6 %.

## 2. p95 latency, by environment

```promql
histogram_quantile(0.95,
  sum by (le, env) (rate(app_request_seconds_bucket{student="DmytroKolisnyk2"}[5m]))
)
```

```
env=integration  0.0266 s   (26.6 ms)
env=prod         0.0188 s   (18.8 ms)
```

**Integration has the worse p95.** Both numbers fall into the `(0.025, 0.05]` bucket and are
interpolated inside it, so the honest reading is "integration's p95 sits just above 25 ms and
prod's just under it". The buckets are dense below 10 ms and sparse above, which is where the slow
requests are. That cost is the one I chose (see the pull request).

The same query `by (le, env, route)` says where the time goes:

```
                 integration   prod
/visits           45.5 ms      43.6 ms
/ready            36.5 ms      (none in the window)
/cats              1.0 ms       1.5 ms
/whoami            1.4 ms       1.0 ms
/health            1.7 ms       1.0 ms
/metrics           5.0 ms       4.6 ms
/fail              3.3 ms       (never called)
```

Route by route, the two environments are the same within the width of a bucket (the mean of
`/visits` is 20.9 ms in integration and 19.7 ms in prod). What differs is how often each route is
called, and that is the third query.

## 3. My own: how much of each environment's traffic goes to the database?

```promql
sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2", route=~"/visits|/ready"}[5m]))
/
sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2"}[5m]))
```

```
env=integration  0.409   (41 % of requests open a Postgres connection)
env=prod         0.095   (9.5 %)
```

`/visits` and `/ready` are the only two routes that open a database connection, and they are the
only two routes above 10 ms. So the p95 of an environment is mostly a statement about its mix.
In prod 9.5 % of requests are database requests: the slowest 5 % are all of that kind, and the
95th percentile lands about halfway into them, at 18.8 ms, next to the 19.7 ms mean of `/visits`.
In integration 41 % are, so the 95th percentile sits much further up their own tail, at 26.6 ms.
Had prod's share been under 5 %, its p95 would have been a millisecond or two.

Checked by taking the database routes out of question 2:

```promql
histogram_quantile(0.95,
  sum by (le, env) (rate(app_request_seconds_bucket{student="DmytroKolisnyk2", route!~"/visits|/ready"}[5m]))
)
```

```
env=integration  0.00205 s   (2.1 ms)
env=prod         0.00189 s   (1.9 ms)
```

Without the database the environments are equal. The two different configurations (log level
`debug` against `info`, five cats a page against three) cost nothing I can see at this resolution.

The mix is mine: I wrote the traffic. On real traffic this query is the first one I would run
before believing that one environment is slower than another, because a p95 over all routes
moves when the mix moves, and nothing about the code has to change for that.

## And one I did not expect to need

```promql
sum by (env, copy) (rate(app_requests_total{student="DmytroKolisnyk2"}[5m]))
/ ignoring (copy) group_left
sum by (env) (rate(app_requests_total{student="DmytroKolisnyk2"}[5m]))
```

```
env=integration copy=0  0.501    copy=1  0.499
env=prod        copy=0  0.503    copy=1  0.497
```

The pool splits evenly. The same query asked two minutes after prod was deployed said 4 % and
96 %: with only a minute of samples, `rate` over `[5m]` is an extrapolation from two or three
points, and a copy whose counter started a scrape later looks idle. A rate is only as old as its
window.

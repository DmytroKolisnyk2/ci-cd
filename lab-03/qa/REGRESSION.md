# Regression: the 502 that proved nothing

**Incident.** In lab 2 I wrote `test_price_without_partner_is_502`: call `/price/MK-II` with no
partner running and expect 502. It was green for the wrong reason. My laptop has no host called
`partner`, so the name lookup failed before any request left. A wrong path or a typo in
`PARTNER_URL` would have given the same 502 and the same green test. I deleted it.

**The case it produced:** `test_price_names_the_sku_and_where_it_asked` in `test_scenarios.py`.
In both profiles it first checks that the answer names the SKU and that `source` ends in
`/v1/catalog/MK-II`, the path the partner serves. Only then does it accept the status: 502 with
an `error` when there is no partner, 200 with currency `UAH` when the stub is up. A 502 now has
to come from the right request.

**The check to require.** A branch rule on `main` would require the checks `qa / qa (none)` and
`qa / qa (partner)`. Those are job names as the caller's run shows them. Rename the job in
`_qa.yml` or the call in `pipeline-lab-03.yml`, and the rule waits for a check that no longer
reports.

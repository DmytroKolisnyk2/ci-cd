# Lab 5 — three environments, one artifact

**Two sections, plus bonuses. Due Wednesday 16 December, 23:59 Kyiv.** After that, 80% maximum.

Your place from lab 4 stays where it is. This lab puts something *in* it — your application, three
times, each copy configured differently, all three from **one image you built once**.

Given: `app.py`, `requirements.txt`, `.env.example`, `sql/init.sql`. **Do not change `app.py`** — it
already answers `/health`, `/ready` and `/cats`, and `/ready` returns a hash of the configuration it
was started with, which is how you will be able to tell your three environments apart.

Your repository must be **public** for this lab. Environment protection rules are free on public
repositories and a paid feature on private ones; if yours stays private, say so in one line in the
pull request and the gate costs you nothing.

Your three addresses:

```
https://grizik.tech/<your-github-login>/dev/
https://grizik.tech/<your-github-login>/qa/
https://grizik.tech/<your-github-login>/prod/
```

One published port, which is the one you already have. Your own nginx decides which copy a request
reaches — the proxy you wrote in lab 4 is what makes three environments possible on one port.

---

> ### The questions are part of the lab
>
> Every **Answer in your pull request** line below is a question, and an unanswered question is an
> unfinished section. The checks can tell you whether your pipeline works; they cannot tell you
> whether you know why. That half is read, and it is read from your pull-request description.
>
> Answers go in the template's headings — the measurements under **The measurements**, the
> trade-offs under **Alternatives, and the price of what I chose**, the rest under **What I did**.
> One or two lines each. The numbers and the real error text are the evidence; nobody wants an essay.
>
> A pull request with an empty heading is sent back automatically, before anyone reads it.

## Section 1 · Three of them, and they really differ

**Write:** `lab-05/terraform/**`, `lab-05/nginx.conf.tftpl`, `.github/workflows/lab-05.yml`

**What it must achieve:**

- `dev`, `qa` and `prod` exist as **GitHub Environments** in your repository, and each deploy job
  says which one it is deploying to
- each environment holds **its own value for the same secret name and the same variable name**. Not
  three differently-named secrets in one place — the same name, three values, which is the mechanism
- `prod` carries a protection rule, so production waits for a human. That human is you
- all three copies run at once, in your space, behind your nginx, reachable at the three paths above
- **one Postgres, three databases.** `sql/init.sql` creates them; each copy talks to its own
- `/ready` on each of the three returns **three different configuration hashes**. If two match, two
  of your environments are the same environment wearing different names
- the Terraform describes the three copies with **`for_each` over named environments**, not three
  blocks that look alike and not `count` — `count` gave you `web-0` and `web-1` in lab 4, and
  `dev`/`qa`/`prod` are names, not an index
- `prod` is deployable only from `main`

**Answer in your pull request:** the three `/ready` hashes, pasted · which value you put in an environment
secret and which in an environment variable, and why that split · what happened the first time you
pushed to `prod`, and what you had to click.

## Section 2 · One artifact, promoted

**Write:** the `resolve` job in `lab-05.yml`, `lab-05/PROMOTION.md`

**What it must achieve:**

- one job resolves your image **by digest**, once, before anything is deployed, and the three deploy
  jobs are handed that digest
- **no `docker build` and no `docker pull` by tag in any deploy job.** The bytes in `prod` are the
  same bytes that were in `dev`. Not rebuilt from the same commit — the same bytes
- `qa` does not start until `dev` succeeded; `prod` does not start until `qa` did
- each deployment is recorded as a **GitHub Deployment**, so your repository's Environments page
  shows what went where, when, and at which digest
- `PROMOTION.md` carries the digest, the three deployment URLs from that page, and the run that put
  them there

**Answer in your pull request:** the digest, and where in your workflow it is decided · what would go wrong
if each environment built its own image from the same commit · one thing that is still not
guaranteed to be identical between your `dev` and your `prod`.

---

## Bonus · reports, cannot cost you marks

**Every bonus is reported in the same pull request**, under the heading it fits. A bonus with a
green check and no answer is not a bonus — the report *is* the work.

### + The suite in front of production

The `_qa.yml` you wrote in lab 3, called against your **`qa` address** instead of a container on the
runner, with its result gating `prod`. The suite already exists; what is new is that the thing it
tests is a deployment.

### + Roll it back

Deploy `prod`, then deploy `prod` again at the **previous** digest, without building anything. Paste
both entries from the Environments page. Say how long it took, and what a user saw in between.

### + The environment that is not an environment

Add a fourth GitHub Environment that deploys nothing — a review gate, with only a protection rule
and no job behind it. Say in one line what it is good for.

### + Your prod database is not a prod database

Three databases in one Postgres server is what most teams do for non-production and what nobody sane
does for production. Name two concrete things that can go wrong because your `prod` data shares a
server with your `dev` data, and what you would change if this were real.

---

## The server, and how to be a good neighbour

Same machine, same limits, same ten deployment slots as lab 4. Three small copies of your app plus
one database fit inside your share comfortably; three copies of the **whole lab 4 stack** would not,
which is why the database and the proxy are shared between your environments and the application is
not.

Your space is still wiped after 48 hours of nobody touching it. Re-running your pipeline is the
repair, and now it has three environments to repair.

## Handing it in

Pull request into your own `main`, template filled in, then a **submission issue** in
[catshop-submissions](https://github.com/kse-ci-cd-basics-course/catshop-submissions/issues/new/choose)
with the PR URL. The issue timestamp is your submission time.

A committed `.env`, a secret pasted into a workflow file, or configuration you cannot explain,
scores zero.

# Drift: one web copy stopped behind Terraform's back

## Where it ran

On the course server, in the `experiment · drift` job of
[run 50478588879](https://github.com/DmytroKolisnyk2/ci-cd/actions/runs/50478588879)
(attempt 2; attempt 1, and run 50476173095 before it, never got a certificate:
`curl: (28) Failed to connect to grizik.tech port 443 after 132768 ms`). I ran
the same experiment on my own engine first, and both gave the same result.

## What I did, and what each side believed

1. Before: 8 requests to `/whoami` answered `catshop-web-0` 4 times and
   `catshop-web-1` 4 times.
2. `docker stop catshop-web-0` through the run's `DOCKER_HOST`. Docker:
   `Exited (0) 4 seconds ago`. Terraform state: still a running container with
   the same id.
3. 20 requests to `https://grizik.tech/dmytrokolisnyk2/health`, each on its own
   connection: **20 of 20 answered 200**, every one in 0.51 to 0.54 s, which is
   the runner's TLS round trip to the server and nothing more. `/whoami`
   answered `catshop-web-1` 8 times out of 8. On my own engine the first
   request after the stop took the full 1 s `proxy_connect_timeout`, and nginx
   logged `upstream timed out (110: Operation timed out) while connecting to
   upstream`; after that `max_fails=1 fail_timeout=10s` kept `web-0` out of the
   pool and no request waited again.
4. `terraform plan -detailed-exitcode` exited **2**:

   ```
   # docker_container.web[0] will be created
   Plan: 1 to add, 0 to change, 0 to destroy.
   ```

   and the plan's JSON listed one change, `docker_container.web[0]: create`.
   Not the network, the volume, the database, the proxy or `web[1]`.
5. Right after that plan, `docker ps -a` no longer listed `catshop-web-0` at
   all. The plan itself had removed the stopped container.
6. `terraform apply` of that plan: `docker_container.web[0]: Creation complete
   after 5s`, `Apply complete! Resources: 1 added, 0 changed, 0 destroyed.`
   `/whoami` then answered `catshop-web-0` 4 times and `catshop-web-1` 4 times
   again, and `plan after the repair: exit 0`.

## Why Terraform knew

Every plan starts with a refresh: the provider reads each resource in the state
back from the Docker API by its id, and for a `docker_container` with
`must_run = true` (the default) a container that is not running is treated as
gone. In provider 3.9.0, `resourceDockerContainerRead` finds it not running,
calls `resourceDockerContainerDelete` on it and clears the id, so the refreshed
state has no `web[0]` and the configuration still asks for one. That is also
why step 4 happened: this plan is not read-only.

## Why one resource and not four

Each resource is read back on its own, and only `web[0]` came back different.
The proxy refers to the copies by **name** (`docker_container.web[*].name`), and
the name of the replacement is the same, so the rendered template does not
change and the proxy is not touched. Had the template used the container ids,
the plan would have been two resources.

## If the state had been deleted instead of the container

Terraform would believe nothing exists: the plan would propose 9 resources to
create while all of them are running. The apply would stop at the first one,
`network with name catshop-net already exists`, and the running stack would be
invisible to Terraform, so nothing could ever destroy it. The course pipeline
calls this the orphaned-stack case; the cure is to clear the space (or
`terraform import` every resource) and apply again.

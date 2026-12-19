# Drift: one web copy stopped behind Terraform's back

## Where it ran

On my own Docker engine, with the same configuration and the same provider
(kreuzwerker/docker 3.9.0, Terraform with local state, names prefixed `l4test`).
The `experiment · drift` job in `lab-04.yml` does the same against the course
server, but on 19 December both attempts died before Terraform started: the
runner could not open a connection to the signer
(`curl: (28) Failed to connect to grizik.tech port 443 after 132768 ms`), while
the deploy jobs of the same runs got their certificates. So the numbers below
are from the local engine.

## What I did, and what each side believed

1. `docker stop l4test-web-0`. Docker: `Exited (0)`. Terraform state: still a
   running container with the same id.
2. 20 requests to `/health` through the proxy, each on its own connection:
   **20 of 20 answered 200, 1.2 s in total.** The first one waited the 1 s
   `proxy_connect_timeout`, nginx logged
   `upstream timed out (110: Operation timed out) while connecting to upstream`
   (a stopped container's address stops answering, it does not refuse), retried
   on `web-1` inside the same request, and marked `web-0` down for 10 s
   (`max_fails=1 fail_timeout=10s`). Every later request went straight to `web-1`.
   `/whoami` answered `l4test-web-1` four times out of four.
3. `terraform plan -detailed-exitcode` exited **2** and printed:

   ```
   # docker_container.web[0] will be created
   Plan: 1 to add, 0 to change, 0 to destroy.
   ```

   Not the network, the volume, the database, the proxy or `web[1]`.
4. After the plan, `docker ps -a` no longer listed `l4test-web-0` at all: the
   plan itself had removed the stopped container.
5. `terraform apply` of that plan: `docker_container.web[0]: Creation complete
   after 1s`, `Apply complete! Resources: 1 added, 0 changed, 0 destroyed.`
   Within 3 s `/whoami` answered `l4test-web-0` and `l4test-web-1` four times
   each, and the next `plan` exited 0.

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

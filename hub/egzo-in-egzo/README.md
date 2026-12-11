# egzo inside an agent sandbox

The egzo hub, and a project linked to it, running **inside one egzo agent**. It is the [`hub/demo`](../demo) setup of
a machine that is itself a sandbox: useful to try the hub without a second machine, to work on the hub's UI from an
agent, or to give an agent its own hub to experiment with.

What you get, on the sandbox's `:8080`:

- a hub, with `admin` and a password you know;
- a demo project, `demo`, linked to it by a real `egzo project register`;
- two templates whose agents are a stand-in TUI: no model, no credential, no network, so nothing costs a model call.
  `coder` answers a line or two and reports `working`/`idle` to egzo, so the hub's status feed and agent pill move;
  `shell` is a small shell;
- a directory workspace `notes`, with two files, for the Files page.

## What the sandbox needs

This runs *inside* an agent, so the agent's own sandbox must allow Docker. egzo's own image does it with
[`egzo-start-docker`](https://github.com/egzo-ai/egzo/blob/main/docs/images.md#docker-inside-an-agent):

- the template does not drop capabilities (`drop_capabilities: false`), so `sudo` works and a daemon can run in the
  agent's container;
- under Kata, the capabilities and security options the daemon needs, and a home disk;
- a port it may expose, `web: 8080/http`, so people can reach the hub.

The agent is given `docker` and `egzo` already. Without those, install them: this example's `setup.sh` only needs the
`egzo` CLI, Docker, `curl`, `openssl` and `sudo`.

## Quick start

From inside the agent, in this directory:

```sh
cp .env.example .env        # set EGZO_ADMIN_PASSWORD
./setup.sh
```

It prints the two addresses. Open `http://localhost:8080` in a terminal of the sandbox, or expose the port and open
it from your browser: the agent asks egzo to `expose` its `web` port, and the address it gets works for anyone signed
in to the hub that runs the sandbox.

Then look around: **Agents** has the two templates and a **Spawn agent** dialog; an agent's page has **Attach** /
**Go to terminal**, and the terminal opens in the sidebar and stays while you browse; **Files** shows `notes`;
**Graph**, **Network**, **Members** and **Advanced** are there too. In the `coder` terminal, type `help`, `count`, or
`what time is it`.

**Rich UI** is off for these agents: it needs AHP, which only the OpenCode and Claude Code harnesses have, and those
need a model credential and the internet, which this demo deliberately avoids.

## Two things the sandbox changes

### A Docker runtime that drops cgroup limits

The cgroup the sandbox runs in must be a plain domain cgroup. When it is a *threaded domain*, the kernel enables no
memory, cpu or pids controller below it, and `runc` kills every container that asks for a limit, with

```
cannot enter cgroupv2 "/sys/fs/cgroup/docker" with domain controllers -- it is in threaded mode
```

egzo asks for limits on its own sidecars, so no container of the project would start. Check it in one line:

```sh
cat /sys/fs/cgroup/cgroup.type      # domain: fine;  domain threaded: nothing nested can have a limit
```

Nothing inside the sandbox can repair it. The kernel keeps a threaded cgroup threaded, a child of it can only be
`threaded` or `domain invalid` and takes no process, and its `cgroup.subtree_control` refuses a controller — so the
usual fix for Docker in a container (create `/sys/fs/cgroup/init`, move the processes there, enable the controllers,
which Kata also calls *cgroup v2 nesting*) cannot run either. The fix belongs where the VM is made: the container's
cgroup has to be created as a domain cgroup in the guest. A Kata guest boots systemd
(`systemd.unit=kata-containers.target` in its kernel command line); the first thing to look at is which cgroup manager
its agent uses for the container, `cgroupfs` (Kata's default, which writes the cgroup itself) or `--systemd-cgroup`
(systemd creates it as a transient scope).

`setup.sh` works around it when it cannot be fixed from here: it registers `/usr/local/bin/runc-nolimits` as Docker's
default runtime (`daemon.json`), a wrapper that removes `.linux.resources` from the OCI spec before `runc` sees it.
Containers then run without limits — which the VM around the agent already bounds — at a cost: agents show
`docker/nolimits` as their runtime, memory reads `0KiB`, and a template's `resources:` do nothing. `egzo system check`
names nothing of this, which is why the failure shows up later, inside `project up`.

### The sandbox's proxy

`egzo project up` hands the link the CLI's `HTTPS_PROXY` (a company proxy, so that a link can reach a hub it cannot
reach directly). Inside a sandbox that proxy is the agent's egress proxy, and it cannot reach `172.17.0.1`, the
sandbox's Docker gateway where the hub answers: the link then fails with `proxyconnect tcp: lookup proxy ...`.

So `setup.sh` runs `egzo project up` and `egzo project register` with the proxy variables unset, and `down.sh` does
the same. The Docker client's own `proxies.default` in `~/.docker/config.json` can stay as it is, which is what lets
generic `docker run` in the agent use the proxy.

A change in egzo would make this unnecessary: the link's own dialer (`internal/hublink`) applies the proxy to every
hub address, including one on loopback or a private network, where a proxy can only get in the way. Bypassing the
proxy for a private or loopback hub — or honouring `NO_PROXY` there — would fix it for every egzo-in-egzo setup.

## Working on the hub's own UI

Build the hub from source and run it as a process instead of the image: it restarts in a second, and the browser
session survives.

```sh
cd /path/to/egzo && make hub-build
HUB_BINARY=/path/to/egzo/bin/egzo-hub ADMIN_PASSWORD=the-one-you-set ./setup.sh
```

After a change to `hub/web/src`, `make hub-build` again, then kill and rerun the same command (it starts the hub when
nothing answers on `:8080`). `make hub-web-test` (Vitest) and `make hub-test` (Go) are the ordinary checks.

## Cleaning up

```sh
./down.sh                       # the project, then the hub
./down.sh --everything          # and the hub's database and the project's volumes
```

## The files

| | |
|---|---|
| `setup.sh`, `down.sh` | the recipe: Docker, the harness image, the hub, the project |
| `compose.yaml`, `.env.example` | the hub, when it runs as the image |
| `runc-nolimits`, `daemon.json` | the cgroup workaround above |
| `harness/` | the stand-in agent image (`Dockerfile`, `demo-tui`) |
| `demo/egzo.yaml` | the demo project, copied to `$DEMO` (default `/tmp/egzo-in-egzo/demo`) |
